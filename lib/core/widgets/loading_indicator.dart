import 'package:flutter/widgets.dart';
import '../ui/gruha_ui.dart';

class SovereignLoadingIndicator extends StatelessWidget {
  final String? message;
  const SovereignLoadingIndicator({super.key, this.message});

  @override
  Widget build(BuildContext context) => GruhaLoadingView(message: message);
}
