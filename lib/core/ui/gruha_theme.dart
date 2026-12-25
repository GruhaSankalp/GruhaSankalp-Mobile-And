import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../constants/app_colors.dart';

/// Custom border-radius scale mirroring web `src/styles/globals.css`.
/// Sharper, refined architectural corners while keeping pills circular.
abstract class GruhaRadius {
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 10;
  static const double lg = 12;
  static const double xl = 14;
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
  static const List<BoxShadow> cardLight = [];
  static const List<BoxShadow> cardDark = [];

  /// Only for things that really float (sheets, map card).
  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x14101828), blurRadius: 16, offset: Offset(0, 4)),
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
    canvas: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    subtle: Color(0xFFF5F6F8),
    border: Color(0xFFEAECF0),
    borderStrong: Color(0xFFD0D5DD),
    heading: Color(0xFF101828),
    body: Color(0xFF344054),
    muted: Color(0xFF667085),
    primary: AppColors.navy900,
    onPrimary: Color(0xFFFFFFFF),
    accent: AppColors.navy900,
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFF5F6F8),
    accentBorder: Color(0xFFEAECF0),
    emerald: Color(0xFF059669),
    emeraldSoft: Color(0xFFECFDF5),
    amber: Color(0xFFD97706),
    amberSoft: Color(0xFFFFFBEB),
    danger: Color(0xFFDC2626),
    dangerSoft: Color(0xFFFEF2F2),
    rose: Color(0xFF143C64),
    roseSoft: Color(0xFFF1F5F9),
    info: Color(0xFF1D4ED8),
    infoSoft: Color(0xFFEFF6FF),
    scrim: Color(0x88071E36),
    glass: Color(0xEBFFFFFF),
    glassBorder: Color(0xCCE2E8F0),
    skeletonBase: Color(0xFFF2F4F7),
    skeletonHighlight: Color(0xFFF9FAFB),
    inputBg: Color(0xFFFFFFFF),
  );

  static const GruhaPalette dark = GruhaPalette(
    isDark: true,
    canvas: AppColors.canvasDark,
    surface: AppColors.surfaceDark,
    surfaceElevated: AppColors.surfaceDarkElevated,
    subtle: Color(0xFF1A1F27),
    border: AppColors.borderDark,
    borderStrong: Color(0xFF3A4350),
    heading: Color(0xFFF2F4F7),
    body: Color(0xFFD0D5DD),
    muted: Color(0xFF98A2B3),
    primary: Color(0xFFE4E7EC),
    onPrimary: Color(0xFF101828),
    accent: Color(0xFFE4E7EC),
    onAccent: Color(0xFF101828),
    accentSoft: Color(0xFF1A1F27),
    accentBorder: Color(0xFF272E38),
    emerald: Color(0xFF34D399),
    emeraldSoft: Color(0xFF10261F),
    amber: Color(0xFFFBBF24),
    amberSoft: Color(0xFF2A2210),
    danger: Color(0xFFF87171),
    dangerSoft: Color(0xFF2C1618),
    rose: Color(0xFFD0D5DD),
    roseSoft: Color(0xFF1A1F27),
    info: Color(0xFF84ADFF),
    infoSoft: Color(0xFF14203A),
    scrim: Color(0xB8000000),
    glass: Color(0xE6151920),
    glassBorder: Color(0xCC272E38),
    skeletonBase: Color(0xFF1A1F27),
    skeletonHighlight: Color(0xFF232A34),
    inputBg: Color(0xFF151920),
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
          systemNavigationBarColor: Color(0xFFFFFFFF),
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
        weight: FontWeight.w700,
        color: _p.heading,
        letterSpacing: -0.6,
        height: 1.15,
      );

  TextStyle get h1 => _base(
        size: 22,
        weight: FontWeight.w600,
        color: _p.heading,
        letterSpacing: -0.4,
        height: 1.22,
      );

  TextStyle get h2 => _base(
        size: 18,
        weight: FontWeight.w600,
        color: _p.heading,
        letterSpacing: -0.3,
        height: 1.25,
      );

  TextStyle get h3 => _base(
        size: 15,
        weight: FontWeight.w600,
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

