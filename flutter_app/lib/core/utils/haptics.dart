import 'package:flutter/services.dart';

/// Haptic feedback utilities for zero-cognitive-friction UX
class Haptics {
  /// Light feedback for selections and navigation
  static Future<void> light() async {
    await HapticFeedback.lightImpact();
  }

  /// Medium feedback for confirmations
  static Future<void> medium() async {
    await HapticFeedback.mediumImpact();
  }

  /// Heavy feedback for important actions
  static Future<void> heavy() async {
    await HapticFeedback.heavyImpact();
  }

  /// Selection tick for scrolling/navigation
  static Future<void> selection() async {
    await HapticFeedback.selectionClick();
  }

  /// Success feedback for set validation
  static Future<void> success() async {
    await HapticFeedback.mediumImpact();
  }

  /// Personal Record celebration - triple impact
  static Future<void> personalRecord() async {
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.mediumImpact();
  }

  /// Rest timer end notification
  static Future<void> timerEnd() async {
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 200));
    await HapticFeedback.heavyImpact();
  }

  /// Timer warning (10 seconds remaining)
  static Future<void> timerWarning() async {
    await HapticFeedback.lightImpact();
  }

  /// Error feedback
  static Future<void> error() async {
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 50));
    await HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 50));
    await HapticFeedback.lightImpact();
  }

  /// Button press feedback
  static Future<void> buttonPress() async {
    await HapticFeedback.lightImpact();
  }

  /// Increment/decrement button feedback
  static Future<void> increment() async {
    await HapticFeedback.selectionClick();
  }
}
