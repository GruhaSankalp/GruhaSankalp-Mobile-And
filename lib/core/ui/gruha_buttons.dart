import 'package:flutter/widgets.dart';
import '../constants/app_colors.dart';
import '../utils/haptics.dart';
import 'gruha_feedback.dart';
import 'gruha_icons.dart';
import 'gruha_scaffold.dart';
import 'gruha_theme.dart';

/// `inverse` is the white button for navy backgrounds.
enum GruhaButtonVariant { primary, gold, secondary, outline, ghost, danger, inverse }

enum GruhaButtonSize { sm, md, lg }

/// 100% custom button replacing ElevatedButton / FilledButton / OutlinedButton / TextButton.
class GruhaButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final GruhaButtonVariant variant;
  final GruhaButtonSize size;
  final bool isLoading;
  final bool expand;
  final GruhaIcons? icon;
  final GruhaIcons? trailingIcon;
  final BorderRadius? borderRadius;

  const GruhaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = GruhaButtonVariant.primary,
    this.size = GruhaButtonSize.md,
    this.isLoading = false,
    this.expand = true,
    this.icon,
    this.trailingIcon,
    this.borderRadius,
  });

  @override
  State<GruhaButton> createState() => _GruhaButtonState();
}

class _GruhaButtonState extends State<GruhaButton> {
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;

    late final Color bg;
    late final Color fg;
    Border? border;

    switch (widget.variant) {
      case GruhaButtonVariant.primary:
      case GruhaButtonVariant.gold:
        bg = g.primary;
        fg = g.onPrimary;
      case GruhaButtonVariant.inverse:
        bg = const Color(0xFFFFFFFF);
        fg = AppColors.navy900;
      case GruhaButtonVariant.secondary:
        bg = g.subtle;
        fg = g.heading;
        border = Border.all(color: g.border);
      case GruhaButtonVariant.outline:
        bg = const Color(0x00000000);
        fg = g.heading;
        border = Border.all(color: g.borderStrong);
      case GruhaButtonVariant.ghost:
        bg = const Color(0x00000000);
        fg = g.isDark ? g.accent : g.primary;
      case GruhaButtonVariant.danger:
        bg = g.danger;
        fg = const Color(0xFFFFFFFF);
    }

    final (double height, double hPad, double fontSize, double iconSize) =
        switch (widget.size) {
      GruhaButtonSize.sm => (40.0, 14.0, 13.0, 15.0),
      GruhaButtonSize.md => (48.0, 18.0, 14.0, 16.0),
      GruhaButtonSize.lg => (52.0, 20.0, 15.0, 18.0),
    };

    final radius = widget.borderRadius ?? GruhaRadius.lgAll;

    final inner = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading) ...[
          GruhaSpinner(size: iconSize, color: fg, strokeWidth: 2),
          const SizedBox(width: 8),
        ] else if (widget.icon != null) ...[
          GruhaIcon(widget.icon!, size: iconSize, color: fg),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
            widget.label,
            maxLines: 1,
            style: TextStyle(
              fontFamily: GruhaType.fontFamily,
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: fg,
              letterSpacing: 0.1,
              decoration: TextDecoration.none,
            ),
          ),
          ),
        ),
        if (widget.trailingIcon != null && !widget.isLoading) ...[
          const SizedBox(width: 6),
          GruhaIcon(widget.trailingIcon!, size: iconSize, color: fg),
        ],
      ],
    );

    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      height: height,
      padding: EdgeInsets.symmetric(horizontal: hPad),
      alignment: widget.expand ? Alignment.center : null,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: _focused
            ? Border.all(color: AppColors.steel, width: 2)
            : border,
      ),
      child: inner,
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: _enabled,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (_enabled) {
                Haptics.light();
                widget.onPressed!();
              }
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
          onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
          onTap: _enabled
              ? () {
                  Haptics.light();
                  widget.onPressed!();
                }
              : null,
          child: AnimatedScale(
            scale: _pressed ? 0.975 : 1.0,
            duration: const Duration(milliseconds: 100),
            child: AnimatedOpacity(
              opacity: _enabled ? (_pressed ? 0.88 : 1.0) : 0.45,
              duration: const Duration(milliseconds: 120),
              child: box,
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom circular/rounded icon button replacing Material `IconButton`.
class GruhaIconButton extends StatefulWidget {
  final GruhaIcons icon;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color? backgroundColor;
  final Color? color;
  final Border? border;
  final bool circle;
  final int badgeCount;
  final String? semanticLabel;

  const GruhaIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = 38,
    this.iconSize = 18,
    this.backgroundColor,
    this.color,
    this.border,
    this.circle = false,
    this.badgeCount = 0,
    this.semanticLabel,
  });

  @override
  State<GruhaIconButton> createState() => _GruhaIconButtonState();
}

class _GruhaIconButtonState extends State<GruhaIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final enabled = widget.onPressed != null;
    final bg = widget.backgroundColor ?? g.subtle;
    // Plain icon buttons have no outline; only custom-coloured ones do.
    final fg = widget.color ?? g.heading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTap: enabled
            ? () {
                Haptics.selection();
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: widget.size,
                height: widget.size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg,
                  shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
                  borderRadius: widget.circle ? null : GruhaRadius.mdAll,
                  border: widget.border ??
                      Border.all(
                          color: widget.backgroundColor == null
                              ? const Color(0x00000000)
                              : g.border),
                ),
                child: GruhaIcon(
                  widget.icon,
                  size: widget.iconSize,
                  color: fg.withValues(alpha: enabled ? 1.0 : 0.4),
                ),
              ),
              if (widget.badgeCount > 0)
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    constraints: const BoxConstraints(minWidth: 16),
                    decoration: BoxDecoration(
                      color: AppColors.rose600,
                      borderRadius: GruhaRadius.pillAll,
                      border: Border.all(color: g.surface, width: 1.5),
                    ),
                    child: Text(
                      widget.badgeCount > 9 ? '9+' : '${widget.badgeCount}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: GruhaType.fontFamily,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFFFFFF),
                        height: 1.2,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom floating pill action replacing Material `FloatingActionButton`.
class GruhaFab extends StatelessWidget {
  final String label;
  final GruhaIcons icon;
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const GruhaFab({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.navy950;
    final fg = foregroundColor ?? const Color(0xFFFFFFFF);
    return GruhaSurface(
      onTap: () {
        Haptics.medium();
        onPressed();
      },
      color: bg,
      borderRadius: GruhaRadius.pillAll,
      boxShadow: GruhaShadows.floating,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      semanticLabel: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GruhaIcon(icon, size: 16, color: fg),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              fontFamily: GruhaType.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: fg,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}

