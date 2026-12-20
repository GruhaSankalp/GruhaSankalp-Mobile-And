import 'package:flutter/widgets.dart';
import '../constants/app_colors.dart';
import 'gruha_scaffold.dart';
import 'gruha_theme.dart';

/// Custom lightweight Markdown renderer for Gruha AI responses & Blog guides.
/// Zero third-party / Material dependency.
class GruhaMarkdown extends StatelessWidget {
  final String data;
  final TextStyle? baseStyle;
  final ValueChanged<String>? onLinkTap;

  const GruhaMarkdown({
    super.key,
    required this.data,
    this.baseStyle,
    this.onLinkTap,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final body = baseStyle ?? context.gType.body.copyWith(fontSize: 13.5, height: 1.5);
    final lines = data.replaceAll('\r\n', '\n').split('\n');
    final widgets = <Widget>[];

    for (final raw in lines) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        widgets.add(const SizedBox(height: 6));
        continue;
      }
      if (line.trim() == '---' || line.trim() == '***') {
        widgets.add(const GruhaDivider(spacing: 8));
        continue;
      }
      if (line.startsWith('### ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 3),
          child: Text(line.substring(4), style: context.gType.h3),
        ));
        continue;
      }
      if (line.startsWith('## ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(line.substring(3), style: context.gType.h2.copyWith(fontSize: 16)),
        ));
        continue;
      }
      if (line.startsWith('# ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(line.substring(2), style: context.gType.h1.copyWith(fontSize: 19)),
        ));
        continue;
      }
      if (line.startsWith('> ')) {
        widgets.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: g.accentSoft,
            border: const Border(
              left: BorderSide(color: AppColors.gold500, width: 3),
            ),
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(GruhaRadius.md),
            ),
          ),
          child: _inlineText(context, line.substring(2), body),
        ));
        continue;
      }
      if (RegExp(r'^[-*•]\s+').hasMatch(line.trimLeft())) {
        final content = line.trimLeft().replaceFirst(RegExp(r'^[-*•]\s+'), '');
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 7, right: 8, left: 2),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: AppColors.gold500,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(child: _inlineText(context, content, body)),
            ],
          ),
        ));
        continue;
      }
      final numMatch = RegExp(r'^(\d+\.)\s+(.*)$').firstMatch(line.trimLeft());
      if (numMatch != null) {
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  numMatch.group(1)!,
                  style: body.copyWith(fontWeight: FontWeight.w700, color: AppColors.gold600),
                ),
              ),
              Expanded(child: _inlineText(context, numMatch.group(2)!, body)),
            ],
          ),
        ));
        continue;
      }
      widgets.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: _inlineText(context, line, body),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  Widget _inlineText(BuildContext context, String text, TextStyle base) {
    final g = context.gruha;
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`|\[([^\]]+)\]\(([^)]+)\)');
    var cursor = 0;

    for (final m in pattern.allMatches(text)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, m.start)));
      }
      if (m.group(1) != null) {
        spans.add(TextSpan(
          text: m.group(1),
          style: base.copyWith(fontWeight: FontWeight.w700, color: g.heading),
        ));
      } else if (m.group(2) != null) {
        spans.add(TextSpan(
          text: ' ${m.group(2)} ',
          style: base.copyWith(
            fontSize: (base.fontSize ?? 13.5) - 1,
            fontWeight: FontWeight.w600,
            color: g.heading,
            backgroundColor: g.subtle,
          ),
        ));
      } else if (m.group(3) != null) {
        final label = m.group(3)!;
        final url = m.group(4) ?? '';
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(
            onTap: onLinkTap == null ? null : () => onLinkTap!(url),
            child: Text(
              label,
              style: base.copyWith(
                color: g.isDark ? AppColors.gold400 : AppColors.navy700,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ));
      }
      cursor = m.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return RichText(text: TextSpan(style: base, children: spans));
  }
}

