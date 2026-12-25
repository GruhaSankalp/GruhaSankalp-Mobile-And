import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/config/app_config.dart';
import 'app/router/app_router.dart';
import 'core/config/env_config.dart';
import 'core/ui/gruha_app.dart';
import 'features/properties/presentation/providers/app_prefs_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  EnvConfig.initialize();
  await AppConfig.initialize();
  runApp(
    const ProviderScope(
      child: GruhaSankalpApp(),
    ),
  );
}

class GruhaSankalpApp extends ConsumerStatefulWidget {
  const GruhaSankalpApp({super.key});

  @override
  ConsumerState<GruhaSankalpApp> createState() => _GruhaSankalpAppState();
}

class _GruhaSankalpAppState extends ConsumerState<GruhaSankalpApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final prefs = ref.watch(appPrefsProvider);
    final isDark = switch (prefs.themeMode) {
      GruhaThemeMode.dark => true,
      GruhaThemeMode.light => false,
      GruhaThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };

    return GruhaApp(
      router: router,
      isDark: isDark,
      title: 'GruhaSankalp',
    );
  }
}
