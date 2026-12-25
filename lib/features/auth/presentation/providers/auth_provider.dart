import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final client = ref.watch(apiClientProvider);
  return AuthRemoteDataSourceImpl(client: client);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remote = ref.watch(authRemoteDataSourceProvider);
  final storage = ref.watch(secureStorageServiceProvider);
  return AuthRepositoryImpl(remoteDataSource: remote, storageService: storage);
});

class AuthState {
  final bool isLoading;
  final UserEntity? user;
  final String? errorMessage;
  final bool offlineRestoreFailed;
  final String? verificationToken;
  final String? devOtpCode;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.errorMessage,
    this.offlineRestoreFailed = false,
    this.verificationToken,
    this.devOtpCode,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    bool? isLoading,
    UserEntity? user,
    bool clearUser = false,
    String? errorMessage,
    bool? offlineRestoreFailed,
    String? verificationToken,
    String? devOtpCode,
    bool clearDevOtp = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: errorMessage,
      offlineRestoreFailed:
          offlineRestoreFailed ?? this.offlineRestoreFailed,
      verificationToken: verificationToken ?? this.verificationToken,
      devOtpCode: clearDevOtp ? null : (devOtpCode ?? this.devOtpCode),
    );
  }
}

/// Normalizes a 10-digit Indian mobile number to E.164 (`+91XXXXXXXXXX`).
String normalizeIndianPhone(String raw) {
  final trimmed = raw.trim();
  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return trimmed;
  if (digits.startsWith('91') && digits.length == 12) return '+$digits';
  if (digits.length == 10) return '+91$digits';
  if (trimmed.startsWith('+') && digits.length >= 10 && digits.length <= 15) {
    return '+$digits';
  }
  return '+91$digits';
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  Future<void>? _readyFuture;

  AuthNotifier({required AuthRepository repository})
      : _repository = repository,
        super(const AuthState()) {
    _readyFuture = _init();
  }

  Future<void> ensureReady() => _readyFuture ?? Future.value();

  Future<void> retryRestore() async {
    _readyFuture = _init();
    await _readyFuture;
  }

  Future<void> _init() async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      offlineRestoreFailed: false,
    );
    try {
      final user = await _repository.getCurrentUser();
      if (!mounted) return;
      state = AuthState(isLoading: false, user: user);
    } catch (e) {
      if (!mounted) return;
      state = AuthState(
        isLoading: false,
        offlineRestoreFailed: true,
        errorMessage: _friendly(
          e,
          'Could not connect to verify your session.',
        ),
      );
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(errorMessage: null);
    }
  }

  void forceSignOut() {
    if (!mounted) return;
    if (state.user != null || state.isLoading) {
      state = const AuthState(
        errorMessage: 'Your session expired. Please sign in again.',
      );
    }
  }

  Future<bool> requestOtp(String phone, {String purpose = 'signup'}) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      clearDevOtp: true,
    );
    try {
      final result = await _repository.requestOtp(
        normalizeIndianPhone(phone),
        purpose: purpose,
      );
      state = state.copyWith(isLoading: false, devOtpCode: result.devCode);
      return result.sent;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendly(e, 'Could not send OTP. Please try again.'),
      );
      return false;
    }
  }

  Future<String?> verifyOtp(String phone, String code) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final token =
          await _repository.verifyOtp(normalizeIndianPhone(phone), code);
      state = state.copyWith(isLoading: false, verificationToken: token);
      return token;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendly(e, 'Invalid OTP. Please try again.'),
      );
      return null;
    }
  }

  Future<bool> loginWithPassword({
    required String emailOrPhone,
    required String password,
    bool rememberMe = true,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final id = emailOrPhone.contains('@')
          ? emailOrPhone.trim()
          : normalizeIndianPhone(emailOrPhone);
      final user = await _repository.loginWithPassword(
        emailOrPhone: id,
        password: password,
        rememberMe: rememberMe,
      );
      state = AuthState(isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendly(e, 'Sign in failed. Check your details.'),
      );
      return false;
    }
  }

  Future<bool> loginWithPhone({
    String? verificationToken,
    int roleId = RoleIds.buyer,
  }) async {
    final token = verificationToken ?? state.verificationToken;
    if (token == null || token.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Please verify the OTP first.',
      );
      return false;
    }
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final user = await _repository.loginWithPhone(
        verificationToken: token,
        roleId: roleId,
      );
      state = AuthState(isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendly(e, 'Phone sign-in failed. Try again.'),
      );
      return false;
    }
  }

  Future<bool> signup({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserPersona persona,
    String? verificationToken,
  }) async {
    final token = verificationToken ?? state.verificationToken;
    if (token == null || token.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Please verify the OTP first.',
      );
      return false;
    }
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final user = await _repository.signup(
        fullName: fullName.trim(),
        email: email.trim(),
        phoneE164: normalizeIndianPhone(phone),
        password: password,
        roleId: personaToRoleId(persona),
        verificationToken: token,
      );
      state = AuthState(isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendly(e, 'Could not create your account.'),
      );
      return false;
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    String? phone,
    String? city,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final updated = await _repository.updateProfile(
        fullName: fullName.trim(),
        phone: (phone != null && phone.trim().isNotEmpty)
            ? normalizeIndianPhone(phone)
            : null,
        city: (city != null && city.trim().isNotEmpty) ? city.trim() : null,
      );
      state = AuthState(isLoading: false, user: updated);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendly(e, 'Could not update profile.'),
      );
      return false;
    }
  }

  Future<bool> verifyPhone(String verificationToken) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final updated = await _repository.verifyPhone(verificationToken);
      state = AuthState(isLoading: false, user: updated);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendly(e, 'Could not verify mobile number.'),
      );
      return false;
    }
  }

  Future<bool> updateRole(UserPersona persona) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final updated = await _repository.updateRole(persona);
      state = AuthState(isLoading: false, user: updated);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendly(e, 'Could not switch role.'),
      );
      return false;
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    state = const AuthState();
  }

  /// Permanently removes the account on the server, then signs out here.
  Future<bool> deleteAccount(AuthRemoteDataSource remote) async {
    try {
      await remote.deleteAccount();
      await signOut();
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: _friendly(e, 'Could not delete your account.'),
      );
      return false;
    }
  }

  String _friendly(Object e, String fallback) {
    if (e is AppException) {
      final m = e.message;
      if (m.trim().isEmpty) return fallback;
      return m;
    }
    if (e is FormatException) return e.message;
    return fallback;
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  final notifier = AuthNotifier(repository: repo);
  ref.listen<int>(sessionExpiredSignalProvider, (prev, next) {
    if (prev != null && next != prev) {
      notifier.forceSignOut();
    }
  });
  return notifier;
});
