import 'package:flutter/widgets.dart';
import '../constants/app_colors.dart';
import '../utils/haptics.dart';
import 'gruha_icons.dart';
import 'gruha_theme.dart';

/// Custom checkbox replacing Material `Checkbox` / `CheckboxListTile`.
class GruhaCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;

  const GruhaCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: value ? g.primary : const Color(0x00000000),
        borderRadius: GruhaRadius.smAll,
        border: Border.all(
          color: value ? g.primary : g.borderStrong,
          width: 1.5,
        ),
      ),
      child: value
          ? GruhaIcon(GruhaIcons.check, size: 13, color: g.onPrimary, strokeWidth: 2.5)
          : null,
    );

    if (label == null) {
      return Semantics(
        checked: value,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            Haptics.selection();
            onChanged(!value);
          },
          child: Padding(padding: const EdgeInsets.all(4), child: box),
        ),
      );
    }

    return Semantics(
      checked: value,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Haptics.selection();
          onChanged(!value);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              box,
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label!,
                  style: context.gType.body.copyWith(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom toggle switch replacing Material `Switch` / `SwitchListTile`.
class GruhaSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const GruhaSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Semantics(
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Haptics.selection();
          onChanged(!value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOut,
          width: 44,
          height: 25,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: value ? (g.isDark ? AppColors.gold500 : AppColors.navy900) : g.borderStrong,
            borderRadius: GruhaRadius.pillAll,
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 170),
            curve: Curves.easeOutCubic,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: value && g.isDark ? AppColors.navy950 : const Color(0xFFFFFFFF),
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GruhaSwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final GruhaIcons? icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const GruhaSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.selection();
        onChanged(!value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: g.subtle,
                  borderRadius: GruhaRadius.mdAll,
                  border: Border.all(color: g.border),
                ),
                child: GruhaIcon(icon!, size: 16, color: g.heading),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.gType.bodyStrong.copyWith(fontSize: 13.5)),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(subtitle!, style: context.gType.subtext.copyWith(fontSize: 11.5)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            GruhaSwitch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

/// Custom draggable single-value slider replacing Material `Slider`.
class GruhaSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final Color? activeColor;

  const GruhaSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    required this.onChanged,
    this.activeColor,
  });

  double _snap(double raw) {
    final c = raw.clamp(min, max);
    if (divisions == null || divisions! <= 0) return c;
    final step = (max - min) / divisions!;
    return min + ((c - min) / step).round() * step;
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final active = activeColor ?? (g.isDark ? AppColors.gold500 : AppColors.navy900);
    final ratio = max == min ? 0.0 : ((value - min) / (max - min)).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (_, constraints) {
        final w = constraints.maxWidth;
        void update(double dx) {
          if (w <= 0) return;
          final r = (dx / w).clamp(0.0, 1.0);
          onChanged(_snap(min + r * (max - min)));
        }

        final thumbX = (w - 20) * ratio;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => update(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => update(d.localPosition.dx),
          child: SizedBox(
            height: 32,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 4,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: g.borderStrong,
                    borderRadius: GruhaRadius.pillAll,
                  ),
                ),
                Container(
                  height: 4,
                  width: thumbX + 10,
                  decoration: BoxDecoration(
                    color: active,
                    borderRadius: GruhaRadius.pillAll,
                  ),
                ),
                Positioned(
                  left: thumbX,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: active,
                      shape: BoxShape.circle,
                      border: Border.all(color: g.surface, width: 2.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x28000000),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Custom dual-thumb range slider replacing Material `RangeSlider`.
class GruhaRangeSlider extends StatefulWidget {
  final double start;
  final double end;
  final double min;
  final double max;
  final int? divisions;
  final void Function(double start, double end) onChanged;

  const GruhaRangeSlider({
    super.key,
    required this.start,
    required this.end,
    required this.min,
    required this.max,
    this.divisions,
    required this.onChanged,
  });

  @override
  State<GruhaRangeSlider> createState() => _GruhaRangeSliderState();
}

class _GruhaRangeSliderState extends State<GruhaRangeSlider> {
  bool? _draggingStart;

  double _snap(double raw) {
    final c = raw.clamp(widget.min, widget.max);
    if (widget.divisions == null || widget.divisions! <= 0) return c;
    final step = (widget.max - widget.min) / widget.divisions!;
    return widget.min + ((c - widget.min) / step).round() * step;
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final active = g.isDark ? AppColors.gold500 : AppColors.navy900;
    final span = (widget.max - widget.min).abs();
    final rStart = span == 0 ? 0.0 : ((widget.start - widget.min) / span).clamp(0.0, 1.0);
    final rEnd = span == 0 ? 1.0 : ((widget.end - widget.min) / span).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (_, constraints) {
        final w = constraints.maxWidth;
        final usable = (w - 22).clamp(1.0, double.infinity);
        final startX = usable * rStart;
        final endX = usable * rEnd;

        void pickThumb(double dx) {
          final distStart = (dx - (startX + 11)).abs();
          final distEnd = (dx - (endX + 11)).abs();
          _draggingStart = distStart <= distEnd;
        }

        void update(double dx) {
          final r = ((dx - 11) / usable).clamp(0.0, 1.0);
          final val = _snap(widget.min + r * (widget.max - widget.min));
          if (_draggingStart == true) {
            widget.onChanged(val.clamp(widget.min, widget.end), widget.end);
          } else {
            widget.onChanged(widget.start, val.clamp(widget.start, widget.max));
          }
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            pickThumb(d.localPosition.dx);
            update(d.localPosition.dx);
          },
          onHorizontalDragStart: (d) => pickThumb(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => update(d.localPosition.dx),
          onHorizontalDragEnd: (_) => _draggingStart = null,
          child: SizedBox(
            height: 34,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 4,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: g.borderStrong,
                    borderRadius: GruhaRadius.pillAll,
                  ),
                ),
                Positioned(
                  left: startX + 11,
                  width: (endX - startX).clamp(0.0, double.infinity),
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: active,
                      borderRadius: GruhaRadius.pillAll,
                    ),
                  ),
                ),
                Positioned(
                  left: startX,
                  child: _Thumb(color: active, ring: g.surface),
                ),
                Positioned(
                  left: endX,
                  child: _Thumb(color: active, ring: g.surface),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Thumb extends StatelessWidget {
  final Color color;
  final Color ring;
  const _Thumb({required this.color, required this.ring});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

/// Custom pill chip replacing Material `Chip` / `ChoiceChip` / `ActionChip`.
class GruhaChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final GruhaIcons? icon;
  final GruhaIcons? trailingIcon;
  final Color? selectedColor;
  final Color? selectedTextColor;
  final EdgeInsetsGeometry padding;

  const GruhaChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.trailingIcon,
    this.selectedColor,
    this.selectedTextColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final bg = selected
        ? (selectedColor ?? (g.isDark ? AppColors.gold500 : AppColors.navy900))
        : g.surface;
    final fg = selected
        ? (selectedTextColor ?? (g.isDark ? AppColors.navy950 : const Color(0xFFFFFFFF)))
        : g.body;
    final border = selected
        ? Border.all(color: const Color(0x00000000))
        : Border.all(color: g.border);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null
          ? null
          : () {
              Haptics.selection();
              onTap!();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: padding,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: GruhaRadius.pillAll,
          border: border,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              GruhaIcon(icon!, size: 13.5, color: fg),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: GruhaType.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
                decoration: TextDecoration.none,
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 4),
              GruhaIcon(trailingIcon!, size: 12.5, color: fg),
            ],
          ],
        ),
      ),
    );
  }
}

/// Custom segmented tab bar replacing Material `TabBar` / `SegmentedButton`.
class GruhaSegmentedTabs extends StatelessWidget {
  final List<String> tabs;
  final int activeIndex;
  final ValueChanged<int> onChanged;
  final bool scrollable;

  const GruhaSegmentedTabs({
    super.key,
    required this.tabs,
    required this.activeIndex,
    required this.onChanged,
    this.scrollable = false,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;

    Widget buildTab(int i) {
      final active = i == activeIndex;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Haptics.selection();
          onChanged(i);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            horizontal: scrollable ? 14 : 8,
            vertical: 8,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? g.primary : const Color(0x00000000),
            borderRadius: GruhaRadius.mdAll,
          ),
          child: Text(
            tabs[i],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: GruhaType.fontFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: active ? g.onPrimary : g.muted,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      );
    }

    final bar = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: g.subtle,
        borderRadius: GruhaRadius.lgAll,
        border: Border.all(color: g.border),
      ),
      child: scrollable
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < tabs.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    buildTab(i),
                  ],
                ],
              ),
            )
          : Row(
              children: [
                for (var i = 0; i < tabs.length; i++) Expanded(child: buildTab(i)),
              ],
            ),
    );

    return bar;
  }
}

enum GruhaBadgeTone { navy, gold, emerald, amber, danger, rose, info, muted }

/// Custom pill badge replacing Material `Badge`.
class GruhaBadge extends StatelessWidget {
  final String label;
  final GruhaBadgeTone tone;
  final GruhaIcons? icon;
  final bool solid;

  const GruhaBadge({
    super.key,
    required this.label,
    this.tone = GruhaBadgeTone.navy,
    this.icon,
    this.solid = false,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final (bg, fg, border) = switch (tone) {
      GruhaBadgeTone.navy => solid
          ? (AppColors.navy900, const Color(0xFFFFFFFF), AppColors.navy900)
          : (g.subtle, g.heading, g.border),
      GruhaBadgeTone.gold => solid
          ? (AppColors.gold500, AppColors.navy950, AppColors.gold500)
          : (g.accentSoft, AppColors.gold600, g.accentBorder),
      GruhaBadgeTone.emerald => solid
          ? (AppColors.verifiedEmerald, const Color(0xFFFFFFFF), AppColors.verifiedEmerald)
          : (g.emeraldSoft, g.emerald, g.emerald.withValues(alpha: 0.3)),
      GruhaBadgeTone.amber => solid
          ? (AppColors.warningAmber, const Color(0xFFFFFFFF), AppColors.warningAmber)
          : (g.amberSoft, g.amber, g.amber.withValues(alpha: 0.3)),
      GruhaBadgeTone.danger => solid
          ? (AppColors.alertRed, const Color(0xFFFFFFFF), AppColors.alertRed)
          : (g.dangerSoft, g.danger, g.danger.withValues(alpha: 0.3)),
      GruhaBadgeTone.rose => solid
          ? (AppColors.rose600, const Color(0xFFFFFFFF), AppColors.rose600)
          : (g.roseSoft, g.rose, g.rose.withValues(alpha: 0.3)),
      GruhaBadgeTone.info => solid
          ? (const Color(0xFF1D4ED8), const Color(0xFFFFFFFF), const Color(0xFF1D4ED8))
          : (g.infoSoft, g.info, g.info.withValues(alpha: 0.3)),
      GruhaBadgeTone.muted => (g.subtle, g.muted, g.border),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: GruhaRadius.pillAll,
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            GruhaIcon(icon!, size: 11, color: fg, strokeWidth: 2.1),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: GruhaType.fontFamily,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: 0.15,
              height: 1.15,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}

/// 3-segment password strength indicator (mirrors web `SignupForm.tsx`).
class GruhaPasswordStrengthBar extends StatelessWidget {
  final String password;
  const GruhaPasswordStrengthBar({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();
    final (level, label, color) = password.length < 6
        ? (1, 'Weak', AppColors.alertRed)
        : password.length < 9
            ? (2, 'Fair', AppColors.warningAmber)
            : (3, 'Strong', AppColors.verifiedEmerald);
    final g = context.gruha;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          for (var i = 1; i <= 3; i++) ...[
            Expanded(
              child: Container(
                height: 3.5,
                decoration: BoxDecoration(
                  color: i <= level ? color : g.border,
                  borderRadius: GruhaRadius.pillAll,
                ),
              ),
            ),
            if (i < 3) const SizedBox(width: 4),
          ],
          const SizedBox(width: 8),
          Text(
            label,
            style: context.gType.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

