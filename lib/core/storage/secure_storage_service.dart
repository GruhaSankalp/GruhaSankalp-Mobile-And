import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

class SecureStorageService {
  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
              ),
            );

  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: AppConstants.keyAccessToken, value: token);
  }

  Future<String?> getAccessToken() async {
    return await _storage.read(key: AppConstants.keyAccessToken);
  }

  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: AppConstants.keyRefreshToken, value: token);
  }

  Future<String?> getRefreshToken() async {
    return await _storage.read(key: AppConstants.keyRefreshToken);
  }

  Future<void> saveUserPersona(String persona) async {
    await _storage.write(key: AppConstants.keyUserPersona, value: persona);
  }

  Future<String?> getUserPersona() async {
    return await _storage.read(key: AppConstants.keyUserPersona);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(
      key: AppConstants.keyBiometricEnabled,
      value: enabled.toString(),
    );
  }

  Future<bool> isBiometricEnabled() async {
    final val = await _storage.read(key: AppConstants.keyBiometricEnabled);
    return val == 'true';
  }

  Future<void> setHasSeenOnboarding(bool seen) async {
    await _storage.write(
      key: AppConstants.keyHasSeenOnboarding,
      value: seen.toString(),
    );
  }

  Future<bool> hasSeenOnboarding() async {
    final val = await _storage.read(key: AppConstants.keyHasSeenOnboarding);
    return val == 'true';
  }

  /// Ends the session and removes what that person did on this phone, so the
  /// next account never sees it. Saved homes come back from the server.
  Future<void> clearAuthTokens() async {
    for (final key in const [
      AppConstants.keyAccessToken,
      AppConstants.keyRefreshToken,
      AppConstants.keyFavorites,
      AppConstants.keyCompareSet,
      AppConstants.keyRecentSearches,
    ]) {
      await _storage.delete(key: key);
    }
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  // Generic string-set helpers used by favorites, compare set, recent searches.
  Future<Set<String>> readStringSet(String key) async {
    final raw = await _storage.read(key: key);
    if (raw == null || raw.isEmpty) return <String>{};
    return raw.split('\u0001').where((e) => e.isNotEmpty).toSet();
  }

  Future<void> writeStringSet(String key, Set<String> values) async {
    if (values.isEmpty) {
      await _storage.delete(key: key);
      return;
    }
    await _storage.write(key: key, value: values.join('\u0001'));
  }

  Future<String?> readString(String key) => _storage.read(key: key);

  Future<void> writeString(String key, String value) =>
      _storage.write(key: key, value: value);

  Future<void> writeBool(String key, bool value) =>
      _storage.write(key: key, value: value.toString());

  Future<bool?> readBool(String key) async {
    final v = await _storage.read(key: key);
    if (v == null) return null;
    return v == 'true';
  }
}

