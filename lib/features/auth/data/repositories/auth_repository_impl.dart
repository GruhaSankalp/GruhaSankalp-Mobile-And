import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final SecureStorageService _storage;

  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required SecureStorageService storageService,
  })  : _remote = remoteDataSource,
        _storage = storageService;

  @override
  Future<({bool sent, String? devCode})> requestOtp(
    String phoneE164, {
    String purpose = 'signup',
  }) async {
    final result = await _remote.requestOtp(phoneE164, purpose: purpose);
    return (sent: result.sent, devCode: result.devCode);
  }

  @override
  Future<String> verifyOtp(String phoneE164, String code) {
    return _remote.verifyOtp(phoneE164, code);
  }

  @override
  Future<UserEntity> loginWithPassword({
    required String emailOrPhone,
    required String password,
    bool rememberMe = true,
  }) async {
    final result = await _remote.loginWithPassword(
      emailOrPhone: emailOrPhone,
      password: password,
      rememberMe: rememberMe,
    );
    await _persist(result);
    return result.user;
  }

  @override
  Future<UserEntity> loginWithPhone({
    required String verificationToken,
    required int roleId,
  }) async {
    final result = await _remote.phoneLogin(
      verificationToken: verificationToken,
      roleId: roleId,
    );
    await _persist(result);
    return result.user;
  }

  @override
  Future<UserEntity> signup({
    required String fullName,
    required String email,
    required String phoneE164,
    required String password,
    required int roleId,
    required String verificationToken,
  }) async {
    final result = await _remote.signup(
      fullName: fullName,
      email: email,
      phoneE164: phoneE164,
      password: password,
      roleId: roleId,
      verificationToken: verificationToken,
    );
    await _persist(result);
    return result.user;
  }

  @override
  Future<UserEntity> verifyPhone(String verificationToken) async {
    final token = await _storage.getAccessToken();
    final updated = await _remote.verifyPhone(verificationToken);
    return updated.copyWith(accessToken: token);
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    final token = await _storage.getAccessToken();
    if (token == null || token.isEmpty) return null;
    try {
      final user = await _remote.me();
      // Keep persisted persona aligned with the server's view.
      await _storage.saveUserPersona(user.persona.name);
      return user.copyWith(accessToken: token);
    } on UnauthorizedException {
      await _storage.clearAuthTokens();
      return null;
    } on ForbiddenException {
      await _storage.clearAuthTokens();
      return null;
    } catch (_) {
      // Transient network/server error — preserve stored tokens and surface
      // to caller so offline users aren't kicked back to login.
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    final refresh = await _storage.getRefreshToken();
    await _remote.logout(refreshToken: refresh);
    await _storage.clearAuthTokens();
  }

  @override
  Future<UserEntity> updateProfile({
    required String fullName,
    String? phone,
    String? city,
  }) async {
    final token = await _storage.getAccessToken();
    final updated = await _remote.updateProfile(
      fullName: fullName,
      phone: phone,
      city: city,
    );
    return updated.copyWith(accessToken: token);
  }

  @override
  Future<UserEntity> updateRole(UserPersona persona) async {
    final result = await _remote.updateRole(personaToRoleId(persona));
    await _persist(result);
    return result.user;
  }

  @override
  Future<void> updatePersona(UserPersona persona) async {
    await _storage.saveUserPersona(persona.name);
  }

  Future<void> _persist(AuthResult result) async {
    if (result.accessToken.isNotEmpty) {
      await _storage.saveAccessToken(result.accessToken);
    }
    if (result.refreshToken.isNotEmpty) {
      await _storage.saveRefreshToken(result.refreshToken);
    }
    await _storage.saveUserPersona(result.user.persona.name);
  }
}
