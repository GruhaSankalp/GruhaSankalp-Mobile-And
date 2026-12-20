import 'package:flutter/widgets.dart';
import '../constants/app_colors.dart';
import 'gruha_theme.dart';

/// Exact brand logo matching web `GruhaLogo.tsx` — uses `assets/images/logo.png`
/// on light surfaces and crisp white+gold `assets/images/logo_dark.png` on dark
/// surfaces so the navy mark never blends into dark backgrounds.
class GruhaLogo extends StatelessWidget {
  final bool darkBackground;
  final bool vertical;
  final bool showTagline;
  final double markSize;
  final double fontSize;

  const GruhaLogo({
    super.key,
    this.darkBackground = false,
    this.vertical = false,
    this.showTagline = false,
    this.markSize = 36,
    this.fontSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    final mark = _LogoMark(
      size: markSize,
      darkBackground: darkBackground,
    );
    final wordmark = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          vertical ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontFamily: GruhaType.fontFamily,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.06,
            ),
            children: [
              TextSpan(
                text: 'Gruha',
                style: TextStyle(
                  color: darkBackground
                      ? const Color(0xFFFFFFFF)
                      : AppColors.navy900,
                ),
              ),
              const TextSpan(
                text: 'Sankalp',
                style: TextStyle(color: AppColors.gold500),
              ),
            ],
          ),
        ),
        if (showTagline) ...[
          SizedBox(height: vertical ? 5 : 2),
          Text(
            'REAL ESTATE PLATFORM',
            style: TextStyle(
              fontFamily: GruhaType.fontFamily,
              fontSize: (fontSize * 0.42).clamp(9.0, 12.5),
              fontWeight: FontWeight.w700,
              letterSpacing: vertical ? 2.1 : 1.5,
              color: darkBackground
                  ? const Color(0xFF9FB2C8)
                  : const Color(0xFF667085),
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ],
    );

    if (vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          const SizedBox(height: 14),
          wordmark,
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 10),
        wordmark,
      ],
    );
  }
}

class _LogoMark extends StatelessWidget {
  final double size;
  final bool darkBackground;

  const _LogoMark({
    required this.size,
    required this.darkBackground,
  });

  @override
  Widget build(BuildContext context) {
    if (!darkBackground) {
      return SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          'assets/images/logo.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, __, ___) => CustomPaint(
            painter: _FallbackMarkPainter(),
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/images/logo_dark.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        // Graceful fallback if app was hot-reloaded before bundling new asset.
        errorBuilder: (_, __, ___) => Container(
          padding: EdgeInsets.all(size * 0.14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.gold500.withValues(alpha: 0.55),
              width: 1.5,
            ),
          ),
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => CustomPaint(
              painter: _FallbackMarkPainter(),
            ),
          ),
        ),
      ),
    );
  }
}

class _FallbackMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = AppColors.navy950;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(size.width * 0.24),
      ),
      bg,
    );
    final s = size.width / 24;
    final roof = Paint()
      ..color = AppColors.gold500
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final p = Path()
      ..moveTo(4 * s, 11.5 * s)
      ..lineTo(12 * s, 4.5 * s)
      ..lineTo(20 * s, 11.5 * s)
      ..moveTo(6.5 * s, 11 * s)
      ..lineTo(6.5 * s, 19 * s)
      ..lineTo(17.5 * s, 19 * s)
      ..lineTo(17.5 * s, 11 * s);
    canvas.drawPath(p, roof);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
