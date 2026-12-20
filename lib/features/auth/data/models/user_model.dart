import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.phoneNumber,
    super.fullName,
    super.email,
    required super.persona,
    super.roleId,
    super.roleName,
    super.city,
    super.isVerified,
    super.phoneVerified,
    super.memberSince,
    super.accessToken,
  });

  /// Reads the shape returned by `POST /auth/login`, `/auth/signup`,
  /// `/auth/phone-login` (AuthResponse) or `GET /auth/me` (MeResponse).
  factory UserModel.fromAuthJson(Map<String, dynamic> json, {String? accessToken}) {
    final roleId = (json['roleId'] as num?)?.toInt() ?? 0;
    final roleName = json['roleName'] as String?;
    return UserModel(
      id: json['id']?.toString() ?? '',
      phoneNumber: (json['phone'] as String?) ?? '',
      fullName: json['fullName'] as String?,
      email: json['email'] as String?,
      persona: roleIdToPersona(roleId),
      roleId: roleId,
      roleName: roleName,
      city: json['city'] as String?,
      isVerified: json['kycVerified'] as bool? ?? false,
      phoneVerified: json['phoneVerified'] as bool? ?? false,
      memberSince: _parseDate(json['memberSince']),
      accessToken: accessToken ?? json['accessToken'] as String?,
    );
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is String && raw.isNotEmpty) return DateTime.tryParse(raw);
    return null;
  }
}

/// Wraps the token set returned by auth endpoints so the repository can
/// persist them without peeking into datasource internals.
class AuthResult {
  final UserModel user;
  final String accessToken;
  final String refreshToken;
  final DateTime? expiresAt;

  const AuthResult({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    this.expiresAt,
  });

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    final access = json['accessToken'] as String? ?? '';
    final refresh = json['refreshToken'] as String? ?? '';
    final expiresAt = json['expiresAt'] is String
        ? DateTime.tryParse(json['expiresAt'] as String)
        : null;
    return AuthResult(
      user: UserModel.fromAuthJson(json, accessToken: access),
      accessToken: access,
      refreshToken: refresh,
      expiresAt: expiresAt,
    );
  }
}

class OtpRequestResult {
  final bool sent;
  final String? devCode;
  const OtpRequestResult({required this.sent, this.devCode});
}
