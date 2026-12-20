import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/env_config.dart';
import '../constants/app_constants.dart';
import '../exceptions/app_exceptions.dart';
import '../storage/secure_storage_service.dart';
import 'auth_interceptor.dart';

/// Incrementing signal emitted whenever refresh fails and tokens are cleared.
final sessionExpiredSignalProvider = StateProvider<int>((ref) => 0);

final dioProvider = Provider<Dio>((ref) {
  final storage = ref.watch(secureStorageServiceProvider);
  final baseOptions = BaseOptions(
    baseUrl: EnvConfig.current.apiBaseUrl,
    connectTimeout: AppConstants.connectTimeout,
    receiveTimeout: AppConstants.receiveTimeout,
    sendTimeout: AppConstants.sendTimeout,
    headers: {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  );

  final dio = Dio(baseOptions);
  final refreshDio = Dio(baseOptions);

  dio.interceptors.add(
    AuthInterceptor(
      storageService: storage,
      dio: dio,
      refreshDio: refreshDio,
      onSessionExpired: () {
        final current = ref.read(sessionExpiredSignalProvider);
        ref.read(sessionExpiredSignalProvider.notifier).state = current + 1;
      },
    ),
  );

  if (EnvConfig.isDev && EnvConfig.current.enableLogging) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          debugPrint('[API] ${options.method} ${options.uri}');
          handler.next(options);
        },
        onResponse: (response, handler) {
          debugPrint(
            '[API] ${response.statusCode} ${response.requestOptions.path}',
          );
          handler.next(response);
        },
        onError: (err, handler) {
          debugPrint(
            '[API ERR] ${err.response?.statusCode ?? err.type.name} ${err.requestOptions.path}',
          );
          handler.next(err);
        },
      ),
    );
  }

  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final dio = ref.watch(dioProvider);
  return ApiClient(dio: dio);
});

class ApiClient {
  final Dio _dio;

  ApiClient({required Dio dio}) : _dio = dio;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> uploadFile<T>(
    String path, {
    required File file,
    required String fileFieldName,
    Map<String, dynamic>? extraFields,
    Map<String, dynamic>? queryParameters,
    ProgressCallback? onSendProgress,
  }) async {
    try {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final formData = FormData.fromMap({
        fileFieldName: await MultipartFile.fromFile(
          file.path,
          filename: fileName,
        ),
        if (extraFields != null) ...extraFields,
      });

      return await _dio.post<T>(
        path,
        data: formData,
        queryParameters: queryParameters,
        onSendProgress: onSendProgress,
        options: Options(contentType: 'multipart/form-data'),
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> uploadFiles<T>(
    String path, {
    required List<File> files,
    String fileFieldName = 'files',
    Map<String, dynamic>? extraFields,
    Map<String, dynamic>? queryParameters,
    ProgressCallback? onSendProgress,
  }) async {
    try {
      final multipartFiles = <MultipartFile>[];
      for (final file in files) {
        final fileName = file.path.split(Platform.pathSeparator).last;
        multipartFiles.add(
          await MultipartFile.fromFile(file.path, filename: fileName),
        );
      }
      final formData = FormData.fromMap({
        fileFieldName: multipartFiles,
        if (extraFields != null) ...extraFields,
      });

      return await _dio.post<T>(
        path,
        data: formData,
        queryParameters: queryParameters,
        onSendProgress: onSendProgress,
        options: Options(contentType: 'multipart/form-data'),
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  AppException _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutException(message: 'Request timed out. Please retry.');
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final responseData = error.response?.data;
        String message = 'An unexpected server error occurred.';

        if (responseData is Map<String, dynamic>) {
          final rawMsg = responseData['message']?.toString();
          final rawTitle = responseData['title']?.toString();
          final rawError = responseData['error']?.toString();
          final extractedErrors =
              _extractValidationErrors(responseData['errors']);

          if (extractedErrors != null && extractedErrors.isNotEmpty) {
            message = extractedErrors;
          } else if (rawMsg != null && rawMsg.trim().isNotEmpty) {
            message = rawMsg.trim();
          } else if (rawTitle != null && rawTitle.trim().isNotEmpty) {
            message = rawTitle.trim();
          } else if (rawError != null && rawError.trim().isNotEmpty) {
            message = rawError.trim();
          }
        }

        if (statusCode == 401) {
          return UnauthorizedException(message: message, statusCode: 401);
        } else if (statusCode == 403) {
          return ForbiddenException(message: message, statusCode: 403);
        } else if (statusCode == 404) {
          return NotFoundException(message: message, statusCode: 404);
        } else if (statusCode == 429) {
          return ServerException(
            message:
                'Too many attempts. Please wait a minute and try again.',
            statusCode: 429,
          );
        }
        return ServerException(
          message: message,
          statusCode: statusCode,
          details: responseData,
        );
      case DioExceptionType.cancel:
        return AppException(message: 'Request was cancelled.');
      case DioExceptionType.connectionError:
      default:
        return NetworkException(
          message:
              'Unable to reach GruhaSankalp server. Please check connection.',
        );
    }
  }

  String? _extractValidationErrors(dynamic rawErrors) {
    if (rawErrors == null) return null;
    if (rawErrors is List) {
      final items = rawErrors
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
      return items.isEmpty ? null : items.first;
    }
    if (rawErrors is Map) {
      final messages = <String>[];
      for (final entry in rawErrors.entries) {
        final v = entry.value;
        if (v is List && v.isNotEmpty) {
          messages.add(v.first.toString().trim());
        } else if (v is String && v.trim().isNotEmpty) {
          messages.add(v.trim());
        }
      }
      final nonEmpty = messages.where((m) => m.isNotEmpty).toList();
      return nonEmpty.isEmpty ? null : nonEmpty.join('\n');
    }
    return null;
  }
}
