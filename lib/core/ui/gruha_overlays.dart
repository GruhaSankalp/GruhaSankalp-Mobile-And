import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../constants/app_colors.dart';
import '../utils/haptics.dart';
import 'gruha_buttons.dart';
import 'gruha_icons.dart';
import 'gruha_scaffold.dart';
import 'gruha_theme.dart';

/// Custom slide-up bottom sheet replacing `showModalBottomSheet`.
Future<T?> showGruhaSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double? maxHeightFactor,
  bool dismissible = true,
  bool enableDragDismiss = true,
}) {
  final parentTheme = GruhaTheme.of(context);
  return Navigator.of(context, rootNavigator: true).push<T>(
    PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: dismissible,
      barrierColor: parentTheme.palette.scrim,
      barrierLabel: 'Dismiss sheet',
      transitionDuration: const Duration(milliseconds: 240),
      reverseTransitionDuration: const Duration(milliseconds: 190),
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return GruhaTheme(
          palette: parentTheme.palette,
          child: _SheetContainer(
            maxHeightFactor: maxHeightFactor,
            enableDragDismiss: enableDragDismiss && dismissible,
            child: builder(ctx),
          ),
        );
      },
      transitionsBuilder: (_, animation, __, child) {
        final curved =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    ),
  );
}

class _SheetContainer extends StatefulWidget {
  final Widget child;
  final double? maxHeightFactor;
  final bool enableDragDismiss;

  const _SheetContainer({
    required this.child,
    this.maxHeightFactor,
    required this.enableDragDismiss,
  });

  @override
  State<_SheetContainer> createState() => _SheetContainerState();
}

class _SheetContainerState extends State<_SheetContainer> {
  double _dragOffset = 0;

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final media = MediaQuery.of(context);
    final maxH = media.size.height * (widget.maxHeightFactor ?? 0.92);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Transform.translate(
        offset: Offset(0, _dragOffset),
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(maxHeight: maxH),
          decoration: BoxDecoration(
            color: g.surface,
            borderRadius: GruhaRadius.sheetTop,
            border: Border(top: BorderSide(color: g.border)),
            boxShadow: GruhaShadows.floating,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: widget.enableDragDismiss
                    ? (d) {
                        if (d.delta.dy > 0 || _dragOffset > 0) {
                          setState(() => _dragOffset =
                              (_dragOffset + d.delta.dy).clamp(0, 420));
                        }
                      }
                    : null,
                onVerticalDragEnd: widget.enableDragDismiss
                    ? (d) {
                        if (_dragOffset > 100 ||
                            (d.primaryVelocity ?? 0) > 600) {
                          Navigator.of(context).pop();
                        } else {
                          setState(() => _dragOffset = 0);
                        }
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 8),
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: g.borderStrong,
                        borderRadius: GruhaRadius.pillAll,
                      ),
                    ),
                  ),
                ),
              ),
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: media.viewInsets.bottom > 0
                        ? media.viewInsets.bottom
                        : media.padding.bottom,
                  ),
                  child: widget.child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom centered modal dialog matching web `Modal.tsx`.
Future<T?> showGruhaDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  final parentTheme = GruhaTheme.of(context);
  return Navigator.of(context, rootNavigator: true).push<T>(
    PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: dismissible,
      barrierColor: parentTheme.palette.scrim,
      barrierLabel: 'Dismiss dialog',
      transitionDuration: const Duration(milliseconds: 190),
      reverseTransitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (ctx, _, __) {
        return GruhaTheme(
          palette: parentTheme.palette,
          child: KeyboardListener(
            focusNode: FocusNode()..requestFocus(),
            onKeyEvent: (e) {
              if (dismissible &&
                  e is KeyDownEvent &&
                  e.logicalKey == LogicalKeyboardKey.escape) {
                Navigator.of(ctx).maybePop();
              }
            },
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: parentTheme.palette.surface,
                      borderRadius: GruhaRadius.xxlAll,
                      border: Border.all(color: parentTheme.palette.border),
                      boxShadow: GruhaShadows.floating,
                    ),
                    child: builder(ctx),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionsBuilder: (_, animation, __, child) {
        final c = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(c),
            child: child,
          ),
        );
      },
    ),
  );
}

/// Quick confirmation dialog helper.
Future<bool> showGruhaConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final res = await showGruhaDialog<bool>(
    context,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: ctx.gType.h2),
          const SizedBox(height: 8),
          Text(message, style: ctx.gType.subtext.copyWith(fontSize: 13.5)),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: GruhaButton(
                  label: cancelLabel,
                  variant: GruhaButtonVariant.outline,
                  onPressed: () => Navigator.of(ctx).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GruhaButton(
                  label: confirmLabel,
                  variant: destructive
                      ? GruhaButtonVariant.danger
                      : GruhaButtonVariant.primary,
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return res == true;
}

/// Reusable success header inside modals (matches web `ModalSuccess`).
class GruhaModalSuccess extends StatelessWidget {
  final String title;
  final String message;

  const GruhaModalSuccess({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: g.emeraldSoft,
            shape: BoxShape.circle,
            border: Border.all(color: g.emerald.withValues(alpha: 0.35)),
          ),
          child: GruhaIcon(GruhaIcons.checkCircle, size: 32, color: g.emerald),
        ),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center, style: context.gType.h1.copyWith(fontSize: 19)),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.gType.subtext.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}

/// Custom calendar date picker sheet replacing Material `showDatePicker`.
Future<DateTime?> showGruhaDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  return showGruhaSheet<DateTime>(
    context,
    builder: (ctx) => _GruhaCalendarSheet(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

class _GruhaCalendarSheet extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  const _GruhaCalendarSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  @override
  State<_GruhaCalendarSheet> createState() => _GruhaCalendarSheetState();
}

class _GruhaCalendarSheetState extends State<_GruhaCalendarSheet> {
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    _selected = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _month = DateTime(_selected.year, _selected.month);
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final first = _dateOnly(widget.firstDate);
    final last = _dateOnly(widget.lastDate);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leadOffset = DateTime(_month.year, _month.month, 1).weekday - 1;

    final canPrev =
        _month.isAfter(DateTime(first.year, first.month));
    final canNext =
        _month.isBefore(DateTime(last.year, last.month));

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              GruhaIconButton(
                icon: GruhaIcons.chevronLeft,
                size: 34,
                iconSize: 16,
                onPressed: canPrev
                    ? () => setState(
                          () => _month = DateTime(_month.year, _month.month - 1),
                        )
                    : null,
              ),
              Expanded(
                child: Text(
                  '${_months[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: context.gType.h3,
                ),
              ),
              GruhaIconButton(
                icon: GruhaIcons.chevronRight,
                size: 34,
                iconSize: 16,
                onPressed: canNext
                    ? () => setState(
                          () => _month = DateTime(_month.year, _month.month + 1),
                        )
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: _days
                .map(
                  (d) => Expanded(
                    child: Text(
                      d,
                      textAlign: TextAlign.center,
                      style: context.gType.caption.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.08,
            ),
            itemCount: leadOffset + daysInMonth,
            itemBuilder: (_, idx) {
              if (idx < leadOffset) return const SizedBox.shrink();
              final day = idx - leadOffset + 1;
              final date = DateTime(_month.year, _month.month, day);
              final disabled = date.isBefore(first) || date.isAfter(last);
              final selected = date == _selected;

              return GestureDetector(
                onTap: disabled
                    ? null
                    : () {
                        Haptics.selection();
                        setState(() => _selected = date);
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? g.primary : const Color(0x00000000),
                    borderRadius: GruhaRadius.mdAll,
                    border: selected
                        ? null
                        : (date == _dateOnly(DateTime.now())
                            ? Border.all(color: AppColors.gold500)
                            : null),
                  ),
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontFamily: GruhaType.fontFamily,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: disabled
                          ? g.muted.withValues(alpha: 0.35)
                          : (selected ? g.onPrimary : g.heading),
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          GruhaButton(
            label: 'Confirm Date',
            onPressed: () => Navigator.of(context).pop(_selected),
          ),
        ],
      ),
    );
  }
}

/// Smooth expandable accordion item matching web `HomeFaq.tsx`.
class GruhaAccordion extends StatelessWidget {
  final String title;
  final String content;
  final bool expanded;
  final VoidCallback onToggle;

  const GruhaAccordion({
    super.key,
    required this.title,
    required this.content,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return GruhaSurface(
      onTap: () {
        Haptics.selection();
        onToggle();
      },
      color: g.surface,
      borderRadius: GruhaRadius.lgAll,
      border: Border.all(
        color: expanded ? AppColors.gold500.withValues(alpha: 0.6) : g.border,
      ),
      padding: const EdgeInsets.all(14),
      pressedScale: 0.992,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: context.gType.title.copyWith(fontSize: 13.5),
                ),
              ),
              const SizedBox(width: 8),
              GruhaIcon(
                expanded ? GruhaIcons.chevronUp : GruhaIcons.chevronDown,
                size: 16,
                color: expanded ? AppColors.gold600 : g.muted,
              ),
            ],
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 180),
            crossFadeState:
                expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const GruhaDivider(),
                  const SizedBox(height: 10),
                  Text(
                    content,
                    style: context.gType.subtext.copyWith(
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

