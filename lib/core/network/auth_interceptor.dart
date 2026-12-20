import 'package:dio/dio.dart';
import '../constants/app_constants.dart';
import '../storage/secure_storage_service.dart';

class AuthInterceptor extends QueuedInterceptor {
  final SecureStorageService _storageService;
  final Dio _dio;
  final Dio _refreshDio;
  final void Function()? onSessionExpired;

  AuthInterceptor({
    required SecureStorageService storageService,
    required Dio dio,
    required Dio refreshDio,
    this.onSessionExpired,
  })  : _storageService = storageService,
        _dio = dio,
        _refreshDio = refreshDio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skipAuth'] == true) {
      options.headers.remove(AppConstants.headerAuthorization);
      return handler.next(options);
    }
    final token = await _storageService.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers[AppConstants.headerAuthorization] =
          '${AppConstants.headerBearerPrefix}$token';
    }
    return handler.next(options);
  }

  bool _shouldSkipRefresh(String path) {
    final p = path.toLowerCase();
    return p.contains('/auth/refresh') ||
        p.contains('/auth/login') ||
        p.contains('/auth/signup') ||
        p.contains('/auth/phone-login') ||
        p.contains('/auth/otp/');
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final alreadyRetried = err.requestOptions.extra['authRetried'] == true;
    if (err.response?.statusCode == 401 &&
        !alreadyRetried &&
        err.requestOptions.extra['skipAuth'] != true &&
        !_shouldSkipRefresh(err.requestOptions.path)) {
      final refreshToken = await _storageService.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          // Use a dedicated plain Dio instance so refresh never deadlocks
          // behind this QueuedInterceptor's own lock.
          final refreshResponse = await _refreshDio.post(
            '/v1/auth/refresh',
            data: {'refreshToken': refreshToken},
            options: Options(extra: const {'skipAuth': true}),
          );

          if (refreshResponse.statusCode == 200 &&
              refreshResponse.data != null) {
            final body = refreshResponse.data;
            final data = body is Map ? (body['data'] ?? body) : body;
            final newAccessToken = data is Map ? data['accessToken'] : null;
            final newRefreshToken = data is Map ? data['refreshToken'] : null;

            if (newAccessToken != null &&
                newAccessToken.toString().isNotEmpty) {
              await _storageService.saveAccessToken(newAccessToken.toString());
              if (newRefreshToken != null &&
                  newRefreshToken.toString().isNotEmpty) {
                await _storageService
                    .saveRefreshToken(newRefreshToken.toString());
              }

              final retryOptions = err.requestOptions;
              retryOptions.extra['authRetried'] = true;
              retryOptions.headers[AppConstants.headerAuthorization] =
                  '${AppConstants.headerBearerPrefix}$newAccessToken';

              final retryResponse = await _dio.fetch(retryOptions);
              return handler.resolve(retryResponse);
            }
          }
          await _storageService.clearAuthTokens();
          onSessionExpired?.call();
        } catch (_) {
          await _storageService.clearAuthTokens();
          onSessionExpired?.call();
        }
      } else {
        await _storageService.clearAuthTokens();
        onSessionExpired?.call();
      }
    }
    return handler.next(err);
  }
}
