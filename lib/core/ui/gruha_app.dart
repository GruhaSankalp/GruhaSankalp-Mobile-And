import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'gruha_theme.dart';

/// Pure-Widgets application shell replacing Material `MaterialApp.router`.
class GruhaApp extends StatelessWidget {
  final GoRouter router;
  final bool isDark;
  final String title;

  const GruhaApp({
    super.key,
    required this.router,
    required this.isDark,
    this.title = 'GruhaSankalp',
  });

  @override
  Widget build(BuildContext context) {
    final palette = isDark ? GruhaPalette.dark : GruhaPalette.light;
    return WidgetsApp.router(
      title: title,
      color: palette.primary,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        DefaultWidgetsLocalizations.delegate,
      ],
      builder: (ctx, child) {
        final media = MediaQuery.of(ctx);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: palette.overlayStyle,
          child: MediaQuery(
            data: media.copyWith(
              textScaler: media.textScaler.clamp(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.25,
              ),
            ),
            child: GruhaTheme(
              palette: palette,
              child: DefaultTextStyle(
                style: GruhaType(palette).body,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },
    );
  }
}

