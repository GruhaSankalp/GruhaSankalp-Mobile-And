import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import '../constants/app_colors.dart';
import 'gruha_buttons.dart';
import 'gruha_icons.dart';
import 'gruha_theme.dart';

/// Custom rotating arc progress indicator replacing `CircularProgressIndicator`.
class GruhaSpinner extends StatefulWidget {
  final double size;
  final Color? color;
  final double strokeWidth;

  const GruhaSpinner({
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 2.6,
  });

  @override
  State<GruhaSpinner> createState() => _GruhaSpinnerState();
}

class _GruhaSpinnerState extends State<GruhaSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color ?? GruhaTheme.maybeOf(context)?.palette.primary ?? AppColors.navy900;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => Transform.rotate(
          angle: _ctrl.value * 2 * math.pi,
          child: CustomPaint(
            painter: _SpinnerPainter(color: c, strokeWidth: widget.strokeWidth),
          ),
        ),
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _SpinnerPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inset = rect.deflate(strokeWidth / 2);
    final track = Paint()
      ..color = color.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(inset, track);
    canvas.drawArc(inset, -math.pi / 2, math.pi * 1.15, false, arc);
  }

  @override
  bool shouldRepaint(covariant _SpinnerPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

/// Custom linear progress bar replacing `LinearProgressIndicator`.
class GruhaLinearProgress extends StatelessWidget {
  final double? value; // 0..1, null for subtle indeterminate sweep
  final double height;
  final Color? color;
  final Color? trackColor;

  const GruhaLinearProgress({
    super.key,
    this.value,
    this.height = 5,
    this.color,
    this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final fg = color ?? g.accent;
    final bg = trackColor ?? g.border;

    if (value == null) {
      return _IndeterminateBar(height: height, color: fg, trackColor: bg);
    }

    final clamped = value!.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: GruhaRadius.pillAll,
      child: Container(
        height: height,
        width: double.infinity,
        color: bg,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: clamped,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            height: height,
            decoration: BoxDecoration(
              color: fg,
              borderRadius: GruhaRadius.pillAll,
            ),
          ),
        ),
      ),
    );
  }
}

class _IndeterminateBar extends StatefulWidget {
  final double height;
  final Color color;
  final Color trackColor;

  const _IndeterminateBar({
    required this.height,
    required this.color,
    required this.trackColor,
  });

  @override
  State<_IndeterminateBar> createState() => _IndeterminateBarState();
}

class _IndeterminateBarState extends State<_IndeterminateBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: GruhaRadius.pillAll,
      child: Container(
        height: widget.height,
        color: widget.trackColor,
        child: LayoutBuilder(
          builder: (_, constraints) {
            final w = constraints.maxWidth;
            final seg = w * 0.35;
            return AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) {
                final x = (w + seg) * _ctrl.value - seg;
                return Stack(
                  children: [
                    Positioned(
                      left: x,
                      width: seg,
                      top: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: widget.color,
                          borderRadius: GruhaRadius.pillAll,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Custom shimmer loading skeleton.
class GruhaShimmer extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius borderRadius;

  const GruhaShimmer({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = GruhaRadius.mdAll,
  });

  @override
  State<GruhaShimmer> createState() => _GruhaShimmerState();
}

class _GruhaShimmerState extends State<GruhaShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value * 2 - 1;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(t - 1, 0),
              end: Alignment(t + 1, 0),
              colors: [
                g.skeletonBase,
                g.skeletonHighlight,
                g.skeletonBase,
              ],
            ),
          ),
        );
      },
    );
  }
}

class GruhaPropertyCardShimmer extends StatelessWidget {
  const GruhaPropertyCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: g.surface,
        borderRadius: GruhaRadius.xlAll,
        border: Border.all(color: g.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GruhaShimmer(height: 176, borderRadius: BorderRadius.zero),
          Padding(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GruhaShimmer(width: 140, height: 18),
                SizedBox(height: 8),
                GruhaShimmer(width: 220, height: 14),
                SizedBox(height: 8),
                GruhaShimmer(width: 180, height: 12),
                SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: GruhaShimmer(height: 36)),
                    SizedBox(width: 8),
                    Expanded(child: GruhaShimmer(height: 36)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum GruhaToastKind { success, info, warning, danger }

/// Overlay-based floating toast matching web `Toast.tsx` — zero SnackBar/ScaffoldMessenger.
abstract class GruhaToast {
  static OverlayEntry? _current;
  static Timer? _timer;

  static void show(
    BuildContext context,
    String message, {
    GruhaToastKind kind = GruhaToastKind.info,
    Duration duration = const Duration(milliseconds: 3400),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _timer?.cancel();
    _current?.remove();
    _current = null;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _ToastView(
        message: message,
        kind: kind,
        onDismiss: () {
          if (_current == entry) {
            _timer?.cancel();
            entry.remove();
            _current = null;
          }
        },
      ),
    );

    _current = entry;
    overlay.insert(entry);
    _timer = Timer(duration, () {
      if (_current == entry) {
        entry.remove();
        _current = null;
      }
    });
  }

  static void success(BuildContext context, String msg) =>
      show(context, msg, kind: GruhaToastKind.success);

  static void info(BuildContext context, String msg) =>
      show(context, msg, kind: GruhaToastKind.info);

  static void warning(BuildContext context, String msg) =>
      show(context, msg, kind: GruhaToastKind.warning);

  static void error(BuildContext context, String msg) =>
      show(context, msg, kind: GruhaToastKind.danger);
}

class _ToastView extends StatefulWidget {
  final String message;
  final GruhaToastKind kind;
  final VoidCallback onDismiss;

  const _ToastView({
    required this.message,
    required this.kind,
    required this.onDismiss,
  });

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (bg, accent, icon) = switch (widget.kind) {
      GruhaToastKind.success => (
          const Color(0xF0064E3B),
          const Color(0xFF34D399),
          GruhaIcons.checkCircle,
        ),
      GruhaToastKind.warning => (
          const Color(0xF078350F),
          const Color(0xFFFBBF24),
          GruhaIcons.alertTriangle,
        ),
      GruhaToastKind.danger => (
          const Color(0xF07F1D1D),
          const Color(0xFFFCA5A5),
          GruhaIcons.alertCircle,
        ),
      GruhaToastKind.info => (
          const Color(0xF20B2948),
          const Color(0xFFFFFFFF),
          GruhaIcons.info,
        ),
    };

    final topPad = MediaQuery.paddingOf(context).top;

    return Positioned(
      top: topPad + 12,
      left: 14,
      right: 14,
      child: IgnorePointer(
        ignoring: false,
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.25),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic)),
            child: GestureDetector(
              onTap: widget.onDismiss,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: GruhaRadius.lgAll,
                  border: Border.all(
                    color: accent.withValues(alpha: 0.4),
                  ),
                  boxShadow: GruhaShadows.floating,
                ),
                child: Row(
                  children: [
                    GruhaIcon(icon, size: 18, color: accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: GruhaType.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFFFFFF),
                          height: 1.35,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const GruhaIcon(
                      GruhaIcons.close,
                      size: 14,
                      color: Color(0xCCFFFFFF),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GruhaLoadingView extends StatelessWidget {
  final String? message;
  const GruhaLoadingView({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GruhaSpinner(size: 30, color: g.isDark ? g.accent : g.primary),
            if (message != null && message!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(message!, style: context.gType.subtext),
            ],
          ],
        ),
      ),
    );
  }
}

class GruhaEmptyState extends StatelessWidget {
  final GruhaIcons icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const GruhaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: g.accentSoft,
                borderRadius: GruhaRadius.xlAll,
                border: Border.all(color: g.accentBorder),
              ),
              child: GruhaIcon(icon, size: 26, color: AppColors.steel),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.gType.h2,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.gType.subtext,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              GruhaButton(
                label: actionLabel!,
                expand: false,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class GruhaErrorView extends StatelessWidget {
  final String message;
  final String title;
  final VoidCallback? onRetry;

  const GruhaErrorView({
    super.key,
    required this.message,
    this.title = 'Something went wrong',
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: g.dangerSoft,
                borderRadius: GruhaRadius.xlAll,
                border: Border.all(color: g.danger.withValues(alpha: 0.3)),
              ),
              child: GruhaIcon(GruhaIcons.alertCircle, size: 26, color: g.danger),
            ),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: context.gType.h2),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: context.gType.subtext),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              GruhaButton(
                label: 'Try Again',
                icon: GruhaIcons.refresh,
                expand: false,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Custom pull-to-refresh wrapper replacing Material `RefreshIndicator`.
class GruhaPullToRefresh extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const GruhaPullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  @override
  State<GruhaPullToRefresh> createState() => _GruhaPullToRefreshState();
}

class _GruhaPullToRefreshState extends State<GruhaPullToRefresh> {
  static const double _trigger = 64;
  double _pull = 0;
  bool _refreshing = false;

  Future<void> _triggerRefresh() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _pull = 46;
    });
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
          _pull = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (_refreshing) return false;
        if (n is ScrollUpdateNotification && n.metrics.pixels < 0) {
          final next = (-n.metrics.pixels).clamp(0.0, 96.0);
          if ((next - _pull).abs() > 1) {
            setState(() => _pull = next);
          }
        } else if (n is OverscrollNotification && n.overscroll < 0) {
          final next = (_pull - n.overscroll).clamp(0.0, 96.0);
          if ((next - _pull).abs() > 1) {
            setState(() => _pull = next);
          }
        } else if (n is ScrollEndNotification) {
          if (_pull >= _trigger) {
            _triggerRefresh();
          } else if (_pull > 0) {
            setState(() => _pull = 0);
          }
        }
        return false;
      },
      child: Stack(
        children: [
          widget.child,
          if (_pull > 6 || _refreshing)
            Positioned(
              top: (_pull - 28).clamp(-20.0, 18.0),
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: g.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(color: g.border),
                    boxShadow: g.cardShadow,
                  ),
                  child: _refreshing
                      ? GruhaSpinner(size: 16, color: g.accent)
                      : GruhaIcon(
                          GruhaIcons.refresh,
                          size: 15,
                          color: _pull >= _trigger ? g.accent : g.muted,
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

