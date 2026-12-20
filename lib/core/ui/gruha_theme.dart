import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../constants/app_colors.dart';

/// Custom border-radius scale mirroring web `src/styles/globals.css`.
/// Sharper, refined architectural corners while keeping pills circular.
abstract class GruhaRadius {
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 10;
  static const double xl = 12;
  static const double xxl = 16;
  static const double sheet = 22;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius xxlAll = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );
}

abstract class GruhaSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract class GruhaShadows {
  static const List<BoxShadow> cardLight = [
    BoxShadow(
      color: Color(0x0A071E36),
      blurRadius: 12,
      offset: Offset(0, 3),
    ),
  ];

  static const List<BoxShadow> cardDark = [
    BoxShadow(
      color: Color(0x33000000),
      blurRadius: 14,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> floating = [
    BoxShadow(
      color: Color(0x1F071E36),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}

/// Complete semantic color palette for both light and dark modes.
class GruhaPalette {
  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color subtle;
  final Color border;
  final Color borderStrong;
  final Color heading;
  final Color body;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color accentBorder;
  final Color emerald;
  final Color emeraldSoft;
  final Color amber;
  final Color amberSoft;
  final Color danger;
  final Color dangerSoft;
  final Color rose;
  final Color roseSoft;
  final Color info;
  final Color infoSoft;
  final Color scrim;
  final Color glass;
  final Color glassBorder;
  final Color skeletonBase;
  final Color skeletonHighlight;
  final Color inputBg;

  const GruhaPalette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.subtle,
    required this.border,
    required this.borderStrong,
    required this.heading,
    required this.body,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentBorder,
    required this.emerald,
    required this.emeraldSoft,
    required this.amber,
    required this.amberSoft,
    required this.danger,
    required this.dangerSoft,
    required this.rose,
    required this.roseSoft,
    required this.info,
    required this.infoSoft,
    required this.scrim,
    required this.glass,
    required this.glassBorder,
    required this.skeletonBase,
    required this.skeletonHighlight,
    required this.inputBg,
  });

  static const GruhaPalette light = GruhaPalette(
    isDark: false,
    canvas: Color(0xFFF7F9FC),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    subtle: Color(0xFFF1F5F9),
    border: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    heading: Color(0xFF0B2948),
    body: Color(0xFF17202A),
    muted: Color(0xFF667085),
    primary: AppColors.navy900,
    onPrimary: Color(0xFFFFFFFF),
    accent: AppColors.gold500,
    onAccent: AppColors.navy950,
    accentSoft: Color(0xFFFAF5E4),
    accentBorder: Color(0xFFF1D98D),
    emerald: Color(0xFF059669),
    emeraldSoft: Color(0xFFECFDF5),
    amber: Color(0xFFD97706),
    amberSoft: Color(0xFFFFFBEB),
    danger: Color(0xFFDC2626),
    dangerSoft: Color(0xFFFEF2F2),
    rose: Color(0xFFE11D48),
    roseSoft: Color(0xFFFFF1F2),
    info: Color(0xFF1D4ED8),
    infoSoft: Color(0xFFEFF6FF),
    scrim: Color(0x88071E36),
    glass: Color(0xEBFFFFFF),
    glassBorder: Color(0xCCE2E8F0),
    skeletonBase: Color(0xFFE8EDF3),
    skeletonHighlight: Color(0xFFF6F8FB),
    inputBg: Color(0xFFFFFFFF),
  );

  static const GruhaPalette dark = GruhaPalette(
    isDark: true,
    canvas: AppColors.canvasDark,
    surface: AppColors.surfaceDark,
    surfaceElevated: AppColors.surfaceDarkElevated,
    subtle: Color(0xFF0E2944),
    border: AppColors.borderDark,
    borderStrong: Color(0xFF284D74),
    heading: Color(0xFFF4F7FA),
    body: Color(0xFFE2EAF2),
    muted: Color(0xFF94A8BE),
    primary: AppColors.gold500,
    onPrimary: AppColors.navy950,
    accent: AppColors.gold400,
    onAccent: AppColors.navy950,
    accentSoft: Color(0xFF2A2411),
    accentBorder: Color(0xFF6A5318),
    emerald: Color(0xFF34D399),
    emeraldSoft: Color(0xFF0B2F27),
    amber: Color(0xFFFBBF24),
    amberSoft: Color(0xFF33270B),
    danger: Color(0xFFF87171),
    dangerSoft: Color(0xFF35161A),
    rose: Color(0xFFFB7185),
    roseSoft: Color(0xFF361420),
    info: Color(0xFF60A5FA),
    infoSoft: Color(0xFF102847),
    scrim: Color(0xB8020A14),
    glass: Color(0xE60B2138),
    glassBorder: Color(0xCC1C3856),
    skeletonBase: Color(0xFF102A45),
    skeletonHighlight: Color(0xFF17385B),
    inputBg: Color(0xFF091D31),
  );

  List<BoxShadow> get cardShadow =>
      isDark ? GruhaShadows.cardDark : GruhaShadows.cardLight;

  SystemUiOverlayStyle get overlayStyle => isDark
      ? const SystemUiOverlayStyle(
          statusBarColor: Color(0x00000000),
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: AppColors.canvasDark,
          systemNavigationBarIconBrightness: Brightness.light,
        )
      : const SystemUiOverlayStyle(
          statusBarColor: Color(0x00000000),
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: Color(0xFFF7F9FC),
          systemNavigationBarIconBrightness: Brightness.dark,
        );
}

/// Pure-Widgets typography helper matching web Inter + tabular figures.
class GruhaType {
  static const String fontFamily = 'Inter';
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  final GruhaPalette _p;

  const GruhaType(this._p);

  TextStyle _base({
    required double size,
    required FontWeight weight,
    required Color color,
    double? height,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        fontFeatures: _tabular,
        decoration: TextDecoration.none,
      );

  TextStyle get display => _base(
        size: 28,
        weight: FontWeight.w800,
        color: _p.heading,
        letterSpacing: -0.6,
        height: 1.15,
      );

  TextStyle get h1 => _base(
        size: 22,
        weight: FontWeight.w700,
        color: _p.heading,
        letterSpacing: -0.4,
        height: 1.22,
      );

  TextStyle get h2 => _base(
        size: 18,
        weight: FontWeight.w700,
        color: _p.heading,
        letterSpacing: -0.3,
        height: 1.25,
      );

  TextStyle get h3 => _base(
        size: 15,
        weight: FontWeight.w700,
        color: _p.heading,
        letterSpacing: -0.15,
        height: 1.3,
      );

  TextStyle get title => _base(
        size: 14,
        weight: FontWeight.w600,
        color: _p.heading,
        height: 1.35,
      );

  TextStyle get body => _base(
        size: 14,
        weight: FontWeight.w400,
        color: _p.body,
        height: 1.45,
      );

  TextStyle get bodyStrong => _base(
        size: 14,
        weight: FontWeight.w600,
        color: _p.body,
        height: 1.4,
      );

  TextStyle get subtext => _base(
        size: 12.5,
        weight: FontWeight.w400,
        color: _p.muted,
        height: 1.4,
      );

  TextStyle get label => _base(
        size: 12,
        weight: FontWeight.w600,
        color: _p.body,
        letterSpacing: 0.1,
      );

  TextStyle get micro => _base(
        size: 11,
        weight: FontWeight.w600,
        color: _p.muted,
        letterSpacing: 0.2,
      );

  TextStyle get caption => _base(
        size: 10.5,
        weight: FontWeight.w500,
        color: _p.muted,
        height: 1.2,
      );
}

/// Root theme carrier — zero Material ThemeData dependency.
class GruhaTheme extends InheritedWidget {
  final GruhaPalette palette;
  final GruhaType type;

  GruhaTheme({
    super.key,
    required this.palette,
    required super.child,
  }) : type = GruhaType(palette);

  static GruhaTheme of(BuildContext context) {
    final theme = context.dependOnInheritedWidgetOfExactType<GruhaTheme>();
    assert(theme != null, 'GruhaTheme not found in widget tree');
    return theme!;
  }

  static GruhaTheme? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<GruhaTheme>();
  }

  @override
  bool updateShouldNotify(GruhaTheme oldWidget) =>
      palette.isDark != oldWidget.palette.isDark;
}

extension GruhaThemeContext on BuildContext {
  GruhaTheme get gruhaTheme => GruhaTheme.of(this);
  GruhaPalette get gruha => GruhaTheme.of(this).palette;
  GruhaType get gType => GruhaTheme.of(this).type;
}

