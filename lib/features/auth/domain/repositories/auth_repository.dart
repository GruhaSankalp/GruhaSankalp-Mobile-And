import '../entities/user_entity.dart';

/// All phone numbers are passed as E.164 (`+91XXXXXXXXXX`) at this seam.
abstract class AuthRepository {
  Future<({bool sent, String? devCode})> requestOtp(
    String phoneE164, {
    String purpose,
  });

  /// Returns the server-issued VerificationToken; throws on failure.
  Future<String> verifyOtp(String phoneE164, String code);

  Future<UserEntity> loginWithPassword({
    required String emailOrPhone,
    required String password,
    bool rememberMe,
  });

  Future<UserEntity> loginWithPhone({
    required String verificationToken,
    required int roleId,
  });

  Future<UserEntity> signup({
    required String fullName,
    required String email,
    required String phoneE164,
    required String password,
    required int roleId,
    required String verificationToken,
  });

  Future<UserEntity> verifyPhone(String verificationToken);

  /// Reconstructs the signed-in user from server (`/auth/me`) when a stored
  /// access token exists, falling back to null on any auth error.
  Future<UserEntity?> getCurrentUser();

  Future<void> signOut();

  Future<UserEntity> updateProfile({
    required String fullName,
    String? phone,
    String? city,
  });

  /// Authoritative server-side role switch via `PATCH /v1/auth/me/role`.
  Future<UserEntity> updateRole(UserPersona persona);

  Future<void> updatePersona(UserPersona persona);
}
