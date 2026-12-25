import 'package:flutter/foundation.dart' show kReleaseMode;

enum Environment { dev, staging, prod }

class EnvConfig {
  final Environment environment;
  final String apiBaseUrl;
  final String apiVersion;
  final bool enableLogging;
  final bool fallbackToLocalData;

  const EnvConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.apiVersion,
    required this.enableLogging,
    this.fallbackToLocalData = false,
  });

  static const String _envDefine =
      String.fromEnvironment(
    'ENV',
    defaultValue: kReleaseMode ? 'prod' : 'dev',
  );
  static const String _apiOverride =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  // Android Emulator -> 10.0.2.2 bridges to host loopback.
  // Override at build time with:
  //   --dart-define=ENV=prod
  //   --dart-define=API_BASE_URL=http://192.168.x.x:5158/api
  static const EnvConfig dev = EnvConfig(
    environment: Environment.dev,
    apiBaseUrl: 'http://192.168.31.218:5158/api',
    apiVersion: 'v1',
    enableLogging: true,
    fallbackToLocalData: false,
  );

  static const EnvConfig staging = EnvConfig(
    environment: Environment.staging,
    apiBaseUrl: 'https://staging-api.gruhasankalp.com/api',
    apiVersion: 'v1',
    enableLogging: false,
    fallbackToLocalData: false,
  );

  static const EnvConfig prod = EnvConfig(
    environment: Environment.prod,
    apiBaseUrl: 'https://gruhasankap-api.runasp.net/api',
    apiVersion: 'v1',
    enableLogging: false,
    fallbackToLocalData: false,
  );

  static EnvConfig current = dev;

  static void initialize([Environment? env]) {
    final resolved = env ??
        switch (_envDefine.toLowerCase()) {
          'prod' || 'production' => Environment.prod,
          'staging' => Environment.staging,
          _ => Environment.dev,
        };
    final base = switch (resolved) {
      Environment.prod => prod,
      Environment.staging => staging,
      Environment.dev => dev,
    };
    if (_apiOverride.trim().isNotEmpty) {
      final clean = _apiOverride.trim().replaceAll(RegExp(r'/+$'), '');
      current = EnvConfig(
        environment: base.environment,
        apiBaseUrl: clean,
        apiVersion: base.apiVersion,
        enableLogging: base.enableLogging,
        fallbackToLocalData: base.fallbackToLocalData,
      );
    } else {
      current = base;
    }
  }

  /// True strictly in local dev builds (never staging or prod).
  static bool get isDev => current.environment == Environment.dev;

  /// Origin without trailing `/api` for resolving relative `/uploads/...` URLs.
  static String get originUrl {
    final b = current.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    if (b.endsWith('/api')) {
      return b.substring(0, b.length - 4);
    }
    return b;
  }

  /// Resolves relative media paths like `/uploads/foo.jpg` against backend origin.
  static String? resolveMediaUrl(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '$originUrl$trimmed';
    }
    return '$originUrl/$trimmed';
  }
}
