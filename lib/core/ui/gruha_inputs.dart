import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../constants/app_colors.dart';
import '../utils/haptics.dart';
import 'gruha_icons.dart';
import 'gruha_overlays.dart';
import 'gruha_scaffold.dart';
import 'gruha_theme.dart';

/// 100% custom text input built directly on low-level `EditableText` (zero Material TextField).
class GruhaTextField extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hint;
  final String? errorText;
  final String? helperText;
  final String? prefixText;
  final GruhaIcons? prefixIcon;
  final Widget? suffix;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final bool autofocus;
  final int maxLines;
  final int minLines;
  final int? maxLength;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final TextCapitalization textCapitalization;

  const GruhaTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.errorText,
    this.helperText,
    this.prefixText,
    this.prefixIcon,
    this.suffix,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines = 1,
    this.maxLength,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.done,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  State<GruhaTextField> createState() => _GruhaTextFieldState();
}

class _GruhaTextFieldState extends State<GruhaTextField> {
  late TextEditingController _ctrl;
  late FocusNode _focus;
  bool _ownsCtrl = false;
  bool _ownsFocus = false;
  bool _focused = false;
  bool _obscured = false;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
    if (widget.controller == null) {
      _ctrl = TextEditingController();
      _ownsCtrl = true;
    } else {
      _ctrl = widget.controller!;
    }
    if (widget.focusNode == null) {
      _focus = FocusNode();
      _ownsFocus = true;
    } else {
      _focus = widget.focusNode!;
    }
    _focus.addListener(_onFocusChange);
    _ctrl.addListener(_onTextChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  void _onTextChange() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant GruhaTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText) {
      _obscured = widget.obscureText;
    }
    if (oldWidget.controller != widget.controller) {
      _ctrl.removeListener(_onTextChange);
      if (_ownsCtrl) _ctrl.dispose();
      if (widget.controller == null) {
        _ctrl = TextEditingController();
        _ownsCtrl = true;
      } else {
        _ctrl = widget.controller!;
        _ownsCtrl = false;
      }
      _ctrl.addListener(_onTextChange);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _ctrl.removeListener(_onTextChange);
    if (_ownsCtrl) _ctrl.dispose();
    if (_ownsFocus) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final borderColor = hasError
        ? g.danger
        : _focused
            ? (g.isDark ? AppColors.gold500 : AppColors.navy900)
            : g.border;

    final formatters = <TextInputFormatter>[
      ...?widget.inputFormatters,
      if (widget.maxLength != null)
        LengthLimitingTextInputFormatter(widget.maxLength),
    ];

    final effectiveMaxLines = _obscured ? 1 : widget.maxLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null && widget.label!.isNotEmpty) ...[
          Text(
            widget.label!,
            style: context.gType.label.copyWith(
              color: hasError ? g.danger : g.body,
            ),
          ),
          const SizedBox(height: 6),
        ],
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!widget.enabled) return;
            if (widget.onTap != null) {
              widget.onTap!();
            } else {
              _focus.requestFocus();
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: effectiveMaxLines > 1 ? 11 : 12,
            ),
            decoration: BoxDecoration(
              color: widget.enabled ? g.inputBg : g.subtle,
              borderRadius: GruhaRadius.lgAll,
              border: Border.all(
                color: borderColor,
                width: _focused || hasError ? 1.4 : 1,
              ),
              boxShadow: _focused && !hasError
                  ? [
                      BoxShadow(
                        color: (g.isDark ? AppColors.gold500 : AppColors.navy900)
                            .withValues(alpha: 0.12),
                        blurRadius: 0,
                        spreadRadius: 2.5,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              crossAxisAlignment: effectiveMaxLines > 1
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                if (widget.prefixIcon != null) ...[
                  Padding(
                    padding: EdgeInsets.only(top: effectiveMaxLines > 1 ? 2 : 0),
                    child: GruhaIcon(
                      widget.prefixIcon!,
                      size: 17,
                      color: _focused ? g.heading : g.muted,
                    ),
                  ),
                  const SizedBox(width: 9),
                ],
                if (widget.prefixText != null) ...[
                  Text(
                    widget.prefixText!,
                    style: context.gType.bodyStrong.copyWith(color: g.muted),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Stack(
                    alignment: effectiveMaxLines > 1
                        ? Alignment.topLeft
                        : Alignment.centerLeft,
                    children: [
                      if (_ctrl.text.isEmpty && widget.hint != null)
                        IgnorePointer(
                          child: Text(
                            widget.hint!,
                            maxLines: effectiveMaxLines > 1 ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.gType.body.copyWith(
                              color: g.muted.withValues(alpha: 0.78),
                            ),
                          ),
                        ),
                      EditableText(
                        controller: _ctrl,
                        focusNode: _focus,
                        style: context.gType.body.copyWith(color: g.heading),
                        cursorColor:
                            g.isDark ? AppColors.gold400 : AppColors.navy900,
                        backgroundCursorColor: g.subtle,
                        selectionColor:
                            AppColors.gold500.withValues(alpha: 0.35),
                        obscureText: _obscured,
                        readOnly: widget.readOnly || !widget.enabled,
                        autofocus: widget.autofocus,
                        maxLines: effectiveMaxLines,
                        minLines: widget.minLines,
                        keyboardType: widget.keyboardType,
                        textInputAction: widget.textInputAction,
                        textCapitalization: widget.textCapitalization,
                        inputFormatters: formatters,
                        onChanged: widget.onChanged,
                        onSubmitted: widget.onSubmitted,
                      ),
                    ],
                  ),
                ),
                if (widget.obscureText) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _obscured = !_obscured),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: GruhaIcon(
                        _obscured ? GruhaIcons.eye : GruhaIcons.eyeOff,
                        size: 17,
                        color: g.muted,
                      ),
                    ),
                  ),
                ] else if (widget.suffix != null) ...[
                  const SizedBox(width: 8),
                  widget.suffix!,
                ],
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Text(
            widget.errorText!,
            style: context.gType.caption.copyWith(
              color: g.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
        ] else if (widget.helperText != null && widget.helperText!.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(widget.helperText!, style: context.gType.caption),
        ],
      ],
    );
  }
}

/// Custom dropdown field opening a `GruhaSheet` picker (replaces `DropdownButtonFormField`).
class GruhaDropdownField<T> extends StatelessWidget {
  final String? label;
  final String hint;
  final T? value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T> onChanged;
  final GruhaIcons? prefixIcon;
  final bool searchable;
  final String? errorText;

  const GruhaDropdownField({
    super.key,
    this.label,
    required this.hint,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.prefixIcon,
    this.searchable = false,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final hasValue = value != null;
    final hasError = errorText != null && errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null && label!.isNotEmpty) ...[
          Text(
            label!,
            style: context.gType.label.copyWith(
              color: hasError ? g.danger : g.body,
            ),
          ),
          const SizedBox(height: 6),
        ],
        GruhaSurface(
          onTap: items.isEmpty
              ? null
              : () async {
                  Haptics.selection();
                  final picked = await showGruhaSheet<T>(
                    context,
                    maxHeightFactor: 0.72,
                    builder: (_) => _PickerSheet<T>(
                      title: label ?? hint,
                      items: items,
                      selected: value,
                      itemLabel: itemLabel,
                      searchable: searchable || items.length > 8,
                    ),
                  );
                  if (picked != null) onChanged(picked);
                },
          color: g.inputBg,
          borderRadius: GruhaRadius.lgAll,
          border: Border.all(color: hasError ? g.danger : g.border),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              if (prefixIcon != null) ...[
                GruhaIcon(prefixIcon!, size: 17, color: g.muted),
                const SizedBox(width: 9),
              ],
              Expanded(
                child: Text(
                  hasValue ? itemLabel(value as T) : hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.gType.body.copyWith(
                    color: hasValue ? g.heading : g.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GruhaIcon(GruhaIcons.chevronDown, size: 16, color: g.muted),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Text(
            errorText!,
            style: context.gType.caption.copyWith(
              color: g.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

class _PickerSheet<T> extends StatefulWidget {
  final String title;
  final List<T> items;
  final T? selected;
  final String Function(T) itemLabel;
  final bool searchable;

  const _PickerSheet({
    required this.title,
    required this.items,
    required this.selected,
    required this.itemLabel,
    required this.searchable,
  });

  @override
  State<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

class _PickerSheetState<T> extends State<_PickerSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final filtered = _query.trim().isEmpty
        ? widget.items
        : widget.items
            .where(
              (i) => widget
                  .itemLabel(i)
                  .toLowerCase()
                  .contains(_query.trim().toLowerCase()),
            )
            .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: context.gType.h2),
          if (widget.searchable) ...[
            const SizedBox(height: 12),
            GruhaTextField(
              hint: 'Search...',
              prefixIcon: GruhaIcons.search,
              onChanged: (v) => setState(() => _query = v),
            ),
          ],
          const SizedBox(height: 10),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const GruhaDivider(),
              itemBuilder: (_, idx) {
                final item = filtered[idx];
                final active = item == widget.selected;
                return GruhaListRow(
                  title: widget.itemLabel(item),
                  titleColor: active
                      ? (g.isDark ? AppColors.gold400 : AppColors.navy900)
                      : g.heading,
                  trailing: active
                      ? GruhaIcon(
                          GruhaIcons.checkCircle,
                          size: 18,
                          color: g.isDark ? AppColors.gold400 : AppColors.navy900,
                        )
                      : null,
                  onTap: () {
                    Haptics.selection();
                    Navigator.of(context).pop(item);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom 6-digit OTP box entry built over a hidden EditableText for smooth keyboard + paste.
class GruhaOtpInput extends StatefulWidget {
  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onCompleted;

  const GruhaOtpInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.onCompleted,
  });

  @override
  State<GruhaOtpInput> createState() => _GruhaOtpInputState();
}

class _GruhaOtpInputState extends State<GruhaOtpInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    _focus.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    _focus.removeListener(_refresh);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final text = widget.controller.text;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focus.requestFocus(),
      child: Stack(
        children: [
          Opacity(
            opacity: 0,
            child: SizedBox(
              width: 1,
              height: 1,
              child: EditableText(
                controller: widget.controller,
                focusNode: _focus,
                style: context.gType.body,
                cursorColor: const Color(0x00000000),
                backgroundCursorColor: const Color(0x00000000),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(widget.length),
                ],
                onChanged: (v) {
                  if (v.length == widget.length) {
                    widget.onCompleted?.call(v);
                  }
                },
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < widget.length; i++) ...[
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: g.inputBg,
                      borderRadius: GruhaRadius.lgAll,
                      border: Border.all(
                        color: (_focus.hasFocus && i == text.length)
                            ? AppColors.gold500
                            : (i < text.length ? g.primary : g.border),
                        width: (_focus.hasFocus && i == text.length) ? 1.8 : 1.2,
                      ),
                    ),
                    child: Text(
                      i < text.length ? text[i] : '',
                      style: context.gType.h1.copyWith(fontSize: 20),
                    ),
                  ),
                ),
                if (i < widget.length - 1) const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

