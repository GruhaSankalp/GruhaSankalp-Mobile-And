import 'package:flutter/widgets.dart';
import '../ui/gruha_ui.dart';

class CadastralTrustBadge extends StatelessWidget {
  final int score;
  final bool compact;

  const CadastralTrustBadge({
    super.key,
    required this.score,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final (tone, label, icon) = score >= 90
        ? (GruhaBadgeTone.emerald, compact ? '$score% Verified' : 'Verified · $score%', GruhaIcons.shieldCheck)
        : score >= 75
            ? (GruhaBadgeTone.amber, compact ? '$score% Review' : 'In Review · $score%', GruhaIcons.shield)
            : (GruhaBadgeTone.danger, compact ? 'Pending' : 'Verification Pending', GruhaIcons.alertTriangle);

    return GruhaBadge(
      label: label,
      tone: tone,
      icon: icon,
    );
  }
}
