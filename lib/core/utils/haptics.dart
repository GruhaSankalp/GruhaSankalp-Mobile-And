import 'package:flutter/services.dart';

/// Thin wrapper over HapticFeedback so we can tune or disable globally
/// from a single place later (e.g. respecting a user preference).
abstract class Haptics {
  static bool enabled = true;

  static Future<void> light() async {
    if (!enabled) return;
    await HapticFeedback.lightImpact();
  }

  static Future<void> medium() async {
    if (!enabled) return;
    await HapticFeedback.mediumImpact();
  }

  static Future<void> selection() async {
    if (!enabled) return;
    await HapticFeedback.selectionClick();
  }

  static Future<void> success() async {
    if (!enabled) return;
    // Two short pulses to signal success on both platforms.
    await HapticFeedback.lightImpact();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    await HapticFeedback.mediumImpact();
  }

  static Future<void> warning() async {
    if (!enabled) return;
    await HapticFeedback.heavyImpact();
  }
}
