import 'package:flutter/widgets.dart';
import '../ui/gruha_ui.dart';

class SovereignErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const SovereignErrorView({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return GruhaErrorView(
      message: message,
      onRetry: onRetry,
    );
  }
}
