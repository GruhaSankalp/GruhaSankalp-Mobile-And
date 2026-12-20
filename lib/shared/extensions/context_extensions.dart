import 'package:flutter/widgets.dart';
import '../../core/ui/gruha_ui.dart';

/// Convenience theme + overlay toast extension backed by custom `GruhaTheme`.
extension BuildContextExtensions on BuildContext {
  bool get isDark => gruha.isDark;
  Color get canvasColor => gruha.canvas;
  Color get cardSurface => gruha.surface;
  Color get subtleSurface => gruha.subtle;
  Color get hairlineBorder => gruha.border;
  Color get headingColor => gruha.heading;
  Color get bodyColor => gruha.body;
  Color get mutedColor => gruha.muted;

  void showToast(
    String message, {
    bool isError = false,
    bool isSuccess = false,
    bool isWarning = false,
  }) {
    final kind = isError
        ? GruhaToastKind.danger
        : isWarning
            ? GruhaToastKind.warning
            : isSuccess
                ? GruhaToastKind.success
                : GruhaToastKind.info;
    GruhaToast.show(this, message, kind: kind);
  }
}
