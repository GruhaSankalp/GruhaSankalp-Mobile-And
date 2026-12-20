import 'package:flutter/widgets.dart';
import '../ui/gruha_ui.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionText;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => GruhaSectionHeader(
        title: title,
        subtitle: subtitle,
        actionLabel: actionText,
        onAction: onAction,
      );
}
