import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../../core/config/env_config.dart';

class AppConfig {
  static Future<void> initialize({Environment? env}) async {
    WidgetsFlutterBinding.ensureInitialized();

    // Respect --dart-define=ENV / API_BASE_URL unless explicitly overridden.
    EnvConfig.initialize(env);

    // Lock to portrait orientation for ergonomic thumb-zone usage.
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Color(0x00000000),
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFFF7F9FC),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  }
}
