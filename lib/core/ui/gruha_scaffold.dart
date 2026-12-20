import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import '../utils/haptics.dart';
import 'gruha_icons.dart';
import 'gruha_theme.dart';

/// Custom root layout container replacing Material `Scaffold`.
class GruhaScaffold extends StatelessWidget {
  final Widget? topBar;
  final Widget body;
  final Widget? bottomBar;
  final Widget? floatingAction;
  final Color? backgroundColor;
  final bool extendBody;
  final bool resizeForKeyboard;

  const GruhaScaffold({
    super.key,
    this.topBar,
    required this.body,
    this.bottomBar,
    this.floatingAction,
    this.backgroundColor,
    this.extendBody = false,
    this.resizeForKeyboard = true,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final bg = backgroundColor ?? g.canvas;
    final keyboardInset =
        resizeForKeyboard ? MediaQuery.viewInsetsOf(context).bottom : 0.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: g.overlayStyle,
      child: ColoredBox(
        color: bg,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                if (topBar != null) topBar!,
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: keyboardInset),
                    child: body,
                  ),
                ),
                if (bottomBar != null && !extendBody) bottomBar!,
              ],
            ),
            if (bottomBar != null && extendBody)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: bottomBar!,
              ),
            if (floatingAction != null) floatingAction!,
          ],
        ),
      ),
    );
  }
}

/// Custom architectural header bar replacing Material `AppBar`.
class GruhaTopBar extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget? titleWidget;
  final Widget? leading;
  final bool showBack;
  final VoidCallback? onBack;
  final String fallbackRoute;
  final List<Widget> actions;
  final bool showDivider;
  final Color? backgroundColor;

  const GruhaTopBar({
    super.key,
    this.title,
    this.subtitle,
    this.titleWidget,
    this.leading,
    this.showBack = true,
    this.onBack,
    this.fallbackRoute = '/home',
    this.actions = const [],
    this.showDivider = true,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final topPad = MediaQuery.paddingOf(context).top;

    return Container(
      padding: EdgeInsets.fromLTRB(12, topPad + 6, 12, 8),
      decoration: BoxDecoration(
        color: backgroundColor ?? g.surface,
        border: showDivider
            ? Border(bottom: BorderSide(color: g.border, width: 1))
            : null,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 42),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 8),
            ] else if (showBack) ...[
              GruhaSurface(
                onTap: () {
                  Haptics.light();
                  if (onBack != null) {
                    onBack!();
                  } else if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(fallbackRoute);
                  }
                },
                borderRadius: GruhaRadius.mdAll,
                color: g.subtle,
                border: Border.all(color: g.border),
                padding: const EdgeInsets.all(8),
                semanticLabel: 'Back',
                child: GruhaIcon(
                  GruhaIcons.arrowLeft,
                  size: 18,
                  color: g.heading,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: titleWidget ??
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null)
                        Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.gType.h2.copyWith(fontSize: 17),
                        ),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.gType.caption.copyWith(fontSize: 11),
                        ),
                    ],
                  ),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Custom press-feedback container replacing Material + InkWell + Card.
class GruhaSurface extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Gradient? gradient;
  final Border? border;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final double? width;
  final double? height;
  final AlignmentGeometry? alignment;
  final String? semanticLabel;
  final double pressedScale;
  final Clip clipBehavior;

  const GruhaSurface({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding,
    this.margin,
    this.color,
    this.gradient,
    this.border,
    this.borderRadius,
    this.boxShadow,
    this.width,
    this.height,
    this.alignment,
    this.semanticLabel,
    this.pressedScale = 0.985,
    this.clipBehavior = Clip.none,
  });

  @override
  State<GruhaSurface> createState() => _GruhaSurfaceState();
}

class _GruhaSurfaceState extends State<GruhaSurface> {
  bool _pressed = false;
  bool _focused = false;

  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final radius = widget.borderRadius ?? GruhaRadius.xlAll;
    Widget content = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      width: widget.width,
      height: widget.height,
      margin: widget.margin,
      padding: widget.padding,
      alignment: widget.alignment,
      clipBehavior: widget.clipBehavior,
      decoration: BoxDecoration(
        color: widget.gradient == null ? (widget.color ?? g.surface) : null,
        gradient: widget.gradient,
        borderRadius: radius,
        border: _focused
            ? Border.all(color: g.primary, width: 1.8)
            : widget.border,
        boxShadow: widget.boxShadow,
      ),
      child: widget.child,
    );

    if (!_interactive) return content;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: AnimatedScale(
            scale: _pressed ? widget.pressedScale : 1.0,
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOut,
            child: AnimatedOpacity(
              opacity: _pressed ? 0.9 : 1.0,
              duration: const Duration(milliseconds: 110),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bordered card container built on `GruhaSurface`.
class GruhaCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final BorderRadius? borderRadius;
  final bool elevated;
  final Border? border;
  final Clip clipBehavior;

  const GruhaCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.color,
    this.borderRadius,
    this.elevated = false,
    this.border,
    this.clipBehavior = Clip.none,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return GruhaSurface(
      onTap: onTap,
      padding: padding,
      margin: margin,
      color: color ?? g.surface,
      borderRadius: borderRadius ?? GruhaRadius.xlAll,
      border: border ?? Border.all(color: g.border, width: 1),
      boxShadow: elevated ? g.cardShadow : null,
      clipBehavior: clipBehavior,
      child: child,
    );
  }
}

/// Hairline horizontal/vertical rule replacing Material `Divider`.
class GruhaDivider extends StatelessWidget {
  final double thickness;
  final double spacing;
  final bool vertical;
  final Color? color;

  const GruhaDivider({
    super.key,
    this.thickness = 1,
    this.spacing = 0,
    this.vertical = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.gruha.border;
    if (vertical) {
      return Container(
        margin: EdgeInsets.symmetric(horizontal: spacing),
        width: thickness,
        color: c,
      );
    }
    return Container(
      margin: EdgeInsets.symmetric(vertical: spacing),
      height: thickness,
      width: double.infinity,
      color: c,
    );
  }
}

/// Custom circular monogram / image avatar replacing Material `CircleAvatar`.
class GruhaAvatar extends StatelessWidget {
  final String? text;
  final Widget? child;
  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Border? border;

  const GruhaAvatar({
    super.key,
    this.text,
    this.child,
    this.size = 40,
    this.backgroundColor,
    this.foregroundColor,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final initial = (text?.trim().isNotEmpty ?? false)
        ? text!.trim()[0].toUpperCase()
        : '?';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor ?? g.accentSoft,
        shape: BoxShape.circle,
        border: border ?? Border.all(color: g.accentBorder),
      ),
      child: child ??
          Text(
            initial,
            style: TextStyle(
              fontFamily: GruhaType.fontFamily,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w800,
              color: foregroundColor ?? g.heading,
              decoration: TextDecoration.none,
            ),
          ),
    );
  }
}

/// Custom list row replacing Material `ListTile`.
class GruhaListRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool showChevron;
  final Color? titleColor;

  const GruhaListRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    this.showChevron = false,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final row = Padding(
      padding: padding,
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.gType.bodyStrong.copyWith(
                    fontSize: 13.5,
                    color: titleColor ?? g.heading,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.gType.subtext.copyWith(fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ] else if (showChevron) ...[
            const SizedBox(width: 8),
            GruhaIcon(
              GruhaIcons.chevronRight,
              size: 16,
              color: g.muted,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return row;

    return GruhaSurface(
      onTap: onTap,
      color: const Color(0x00000000),
      borderRadius: GruhaRadius.mdAll,
      pressedScale: 0.992,
      child: row,
    );
  }
}

/// Reusable section heading with optional "See all" action.
class GruhaSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const GruhaSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.gType.h2),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: context.gType.subtext),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          GruhaSurface(
            onTap: () {
              Haptics.selection();
              onAction!();
            },
            color: const Color(0x00000000),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            borderRadius: GruhaRadius.smAll,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel!,
                  style: context.gType.label.copyWith(
                    color: g.isDark ? g.accent : g.primary,
                  ),
                ),
                const SizedBox(width: 2),
                GruhaIcon(
                  GruhaIcons.chevronRight,
                  size: 14,
                  color: g.isDark ? g.accent : g.primary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

