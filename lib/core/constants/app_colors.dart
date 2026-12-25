import 'dart:ui';

/// GruhaSankalp design tokens — refined navy + warm gold accent,
/// clean slate neutrals, and soft semantic status colors.
abstract class AppColors {
  // Navy — brand primary
  static const Color navy950 = Color(0xFF071E36);
  static const Color navy900 = Color(0xFF0B2948);
  static const Color navy800 = Color(0xFF143C64);
  static const Color navy700 = Color(0xFF1E5080);
  static const Color navy600 = Color(0xFF28659E);

  /// Neutral blue-grey for small accents; readable in light and dark.
  static const Color steel = Color(0xFF6B819F);

  // Gold — restrained accent
  static const Color gold600 = Color(0xFF86692C);
  static const Color gold500 = Color(0xFFB59247);
  static const Color gold400 = Color(0xFFC9AD6E);
  static const Color gold200 = Color(0xFFE6D9B8);
  static const Color gold100 = Color(0xFFF0E9D8);
  static const Color gold50 = Color(0xFFF8F6F0);

  // Slate — neutrals
  static const Color slate50 = Color(0xFFF8FAFC);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate200 = Color(0xFFE5EAF0);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate900 = Color(0xFF0F172A);

  // Canvas & Surfaces — Light
  static const Color canvasLight = Color(0xFFF6F8FB);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE6EBF2);

  // Canvas & Surfaces — Dark
  static const Color canvasDark = Color(0xFF0E1116);
  static const Color surfaceDark = Color(0xFF151920);
  static const Color surfaceDarkElevated = Color(0xFF1B2029);
  static const Color borderDark = Color(0xFF272E38);

  // Typography
  static const Color textDark = Color(0xFF101828);
  static const Color textMuted = Color(0xFF667085);
  static const Color textLight = Color(0xFFF4F7FA);
  static const Color textMutedDark = Color(0xFF94A8BE);

  // Status
  static const Color verifiedEmerald = Color(0xFF059669);
  static const Color emerald700 = Color(0xFF047857);
  static const Color emeraldBg = Color(0xFFECFDF5);
  static const Color emeraldBgDark = Color(0xFF0B2F27);
  static const Color warningAmber = Color(0xFFD97706);
  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color amberBgDark = Color(0xFF33270B);
  static const Color alertRed = Color(0xFFDC2626);
  static const Color redBg = Color(0xFFFEF2F2);
  static const Color redBgDark = Color(0xFF35161A);

  // Rose — favorites
  static const Color rose500 = Color(0xFF1E5080);
  static const Color rose600 = Color(0xFF143C64);
  static const Color roseBg = Color(0xFFF1F5F9);
}
