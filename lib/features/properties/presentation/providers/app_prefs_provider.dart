import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/haptics.dart';

enum GruhaThemeMode { light, dark, system }

class AppPrefs {
  final GruhaThemeMode themeMode;
  final bool haptics;
  final bool pushNotifications;
  final String selectedCity;

  const AppPrefs({
    this.themeMode = GruhaThemeMode.light,
    this.haptics = true,
    this.pushNotifications = true,
    this.selectedCity = 'Hyderabad',
  });

  bool resolveDark(BuildContext context) {
    return switch (themeMode) {
      GruhaThemeMode.dark => true,
      GruhaThemeMode.light => false,
      GruhaThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
  }

  AppPrefs copyWith({
    GruhaThemeMode? themeMode,
    bool? haptics,
    bool? pushNotifications,
    String? selectedCity,
  }) {
    return AppPrefs(
      themeMode: themeMode ?? this.themeMode,
      haptics: haptics ?? this.haptics,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      selectedCity: selectedCity ?? this.selectedCity,
    );
  }
}

class AppPrefsNotifier extends StateNotifier<AppPrefs> {
  static const String _themeKey = 'gs_theme_mode';
  static const String _cityKey = 'gs_selected_city';
  final SecureStorageService _storage;

  AppPrefsNotifier(this._storage) : super(const AppPrefs()) {
    _load();
  }

  Future<void> _load() async {
    final theme = await _storage.readString(_themeKey);
    final haptics = await _storage.readBool(AppConstants.keyHapticsEnabled);
    final push = await _storage.readBool(AppConstants.keyPushNotifications);
    final city = await _storage.readString(_cityKey);
    final mode = switch (theme) {
      'dark' => GruhaThemeMode.dark,
      'system' => GruhaThemeMode.system,
      _ => GruhaThemeMode.light,
    };
    Haptics.enabled = haptics ?? true;
    if (mounted) {
      state = state.copyWith(
        themeMode: mode,
        haptics: haptics ?? true,
        pushNotifications: push ?? true,
        selectedCity: (city != null && city.isNotEmpty) ? city : 'Hyderabad',
      );
    }
  }

  Future<void> setTheme(GruhaThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final v = switch (mode) {
      GruhaThemeMode.dark => 'dark',
      GruhaThemeMode.system => 'system',
      GruhaThemeMode.light => 'light',
    };
    await _storage.writeString(_themeKey, v);
  }

  Future<void> setHaptics(bool enabled) async {
    Haptics.enabled = enabled;
    state = state.copyWith(haptics: enabled);
    await _storage.writeBool(AppConstants.keyHapticsEnabled, enabled);
  }

  Future<void> setPushNotifications(bool enabled) async {
    state = state.copyWith(pushNotifications: enabled);
    await _storage.writeBool(AppConstants.keyPushNotifications, enabled);
  }

  Future<void> setCity(String city) async {
    final clean = city.trim().isEmpty ? 'Hyderabad' : city.trim();
    state = state.copyWith(selectedCity: clean);
    await _storage.writeString(_cityKey, clean);
  }
}

final appPrefsProvider =
    StateNotifierProvider<AppPrefsNotifier, AppPrefs>((ref) {
  final storage = ref.watch(secureStorageServiceProvider);
  return AppPrefsNotifier(storage);
});
