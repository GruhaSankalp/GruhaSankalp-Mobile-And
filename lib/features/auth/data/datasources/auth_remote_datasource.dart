import 'package:dio/dio.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../models/user_model.dart';

/// Calls the GruhaSankalp .NET backend at `/api/v1/auth/*`.
///
/// Every response is wrapped in the common envelope:
///   { success: bool, message: string?, data: {...}, errors: any? }
/// We unwrap `data` here and surface backend `message` on failure.
abstract class AuthRemoteDataSource {
  Future<OtpRequestResult> requestOtp(String phoneE164, {String purpose});

  /// Returns the server-issued VerificationToken on success.
  Future<String> verifyOtp(String phoneE164, String code);

  Future<AuthResult> loginWithPassword({
    required String emailOrPhone,
    required String password,
    bool rememberMe,
  });

  /// Completes a phone-OTP login using the VerificationToken produced by
  /// [verifyOtp]. Server auto-provisions a user when none exists.
  Future<AuthResult> phoneLogin({
    required String verificationToken,
    int roleId,
  });

  Future<AuthResult> signup({
    required String fullName,
    required String email,
    required String phoneE164,
    required String password,
    required int roleId,
    required String verificationToken,
  });

  Future<UserModel> verifyPhone(String verificationToken);

  Future<UserModel> me();

  Future<UserModel> updateProfile({
    String? fullName,
    String? phone,
    String? city,
  });

  Future<AuthResult> updateRole(int roleId);

  Future<void> logout({String? refreshToken});

  Future<void> resetPassword(String verificationToken, String newPassword);

  Future<void> deleteAccount();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient _client;
  static const _base = '/v1/auth';

  AuthRemoteDataSourceImpl({required ApiClient client}) : _client = client;

  @override
  Future<OtpRequestResult> requestOtp(String phoneE164,
      {String purpose = 'signup'}) async {
    final res = await _client.post<Map<String, dynamic>>(
      '$_base/otp/request',
      data: {'phone': phoneE164, 'purpose': purpose},
    );
    final data = _unwrap(res);
    return OtpRequestResult(
      sent: data['sent'] as bool? ?? true,
      devCode: data['devCode'] as String?,
    );
  }

  @override
  Future<String> verifyOtp(String phoneE164, String code) async {
    final res = await _client.post<Map<String, dynamic>>(
      '$_base/otp/verify',
      data: {'phone': phoneE164, 'code': code},
    );
    final data = _unwrap(res);
    final verified = data['verified'] as bool? ?? false;
    final token = data['verificationToken'] as String?;
    if (!verified || token == null || token.isEmpty) {
      throw AppException(message: 'Invalid or expired OTP');
    }
    return token;
  }

  @override
  Future<AuthResult> loginWithPassword({
    required String emailOrPhone,
    required String password,
    bool rememberMe = true,
  }) async {
    final res = await _client.post<Map<String, dynamic>>(
      '$_base/login',
      data: {
        'emailOrPhone': emailOrPhone,
        'password': password,
        'rememberMe': rememberMe,
      },
    );
    return AuthResult.fromJson(_unwrap(res));
  }

  @override
  Future<AuthResult> phoneLogin({
    required String verificationToken,
    int roleId = 0,
  }) async {
    final res = await _client.post<Map<String, dynamic>>(
      '$_base/phone-login',
      data: {'idToken': verificationToken, 'role': roleId},
    );
    return AuthResult.fromJson(_unwrap(res));
  }

  @override
  Future<AuthResult> signup({
    required String fullName,
    required String email,
    required String phoneE164,
    required String password,
    required int roleId,
    required String verificationToken,
  }) async {
    final res = await _client.post<Map<String, dynamic>>(
      '$_base/signup',
      data: {
        'fullName': fullName,
        'email': email,
        'phone': phoneE164,
        'password': password,
        'role': roleId,
        'verificationToken': verificationToken,
      },
    );
    return AuthResult.fromJson(_unwrap(res));
  }

  @override
  Future<UserModel> verifyPhone(String verificationToken) async {
    final res = await _client.post<Map<String, dynamic>>(
      '$_base/verify-phone',
      data: {'verificationToken': verificationToken},
    );
    return UserModel.fromAuthJson(_unwrap(res));
  }

  @override
  Future<UserModel> me() async {
    final res = await _client.get<Map<String, dynamic>>('$_base/me');
    return UserModel.fromAuthJson(_unwrap(res));
  }

  @override
  Future<UserModel> updateProfile({
    String? fullName,
    String? phone,
    String? city,
  }) async {
    final res = await _client.patch<Map<String, dynamic>>(
      '$_base/me',
      data: {
        if (fullName != null) 'fullName': fullName,
        if (phone != null) 'phone': phone,
        if (city != null) 'city': city,
      },
    );
    return UserModel.fromAuthJson(_unwrap(res));
  }

  @override
  Future<AuthResult> updateRole(int roleId) async {
    final res = await _client.patch<Map<String, dynamic>>(
      '$_base/me/role',
      data: {'role': roleId},
    );
    return AuthResult.fromJson(_unwrap(res));
  }

  @override
  Future<void> logout({String? refreshToken}) async {
    try {
      await _client.post<Map<String, dynamic>>(
        '$_base/logout',
        data: refreshToken == null ? null : {'refreshToken': refreshToken},
      );
    } catch (_) {
      // Logout is best-effort — the client still clears tokens locally.
    }
  }

  @override
  Future<void> resetPassword(String verificationToken, String newPassword) async {
    final res = await _client.post<Map<String, dynamic>>(
      '$_base/password/reset',
      data: {
        'verificationToken': verificationToken,
        'newPassword': newPassword,
      },
    );
    _unwrap(res);
  }

  @override
  Future<void> deleteAccount() async {
    final res = await _client.delete<Map<String, dynamic>>('$_base/me');
    _unwrap(res);
  }

  /// Unwraps the backend's { success, message, data } envelope and throws
  /// a readable message on failure. Dio already parses JSON responses to
  /// Map when Content-Type is application/json.
  Map<String, dynamic> _unwrap(Response<Map<String, dynamic>> res) {
    final body = res.data;
    if (body == null) {
      throw ServerException(
          message: 'Empty response from server', statusCode: res.statusCode);
    }
    final success = body['success'] as bool? ?? false;
    if (!success) {
      final msg = body['message'] as String? ?? 'Request failed';
      throw ServerException(message: msg, statusCode: res.statusCode);
    }
    final data = body['data'];
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{};
  }
}
