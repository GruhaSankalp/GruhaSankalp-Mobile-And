import 'package:flutter/widgets.dart';
import '../ui/gruha_ui.dart';

class SovereignEmptyState extends StatelessWidget {
  final GruhaIcons icon;
  final String title;
  final String message;
  final String? actionText;
  final VoidCallback? onAction;

  const SovereignEmptyState({
    super.key,
    this.icon = GruhaIcons.search,
    required this.title,
    required this.message,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return GruhaEmptyState(
      icon: icon,
      title: title,
      message: message,
      actionLabel: actionText,
      onAction: onAction,
    );
  }
}
