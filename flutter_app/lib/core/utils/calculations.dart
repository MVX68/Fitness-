import 'dart:math';
import 'package:iron_log/core/constants/app_constants.dart';

/// Result of 1RM calculation
class OneRMResult {
  final double value;
  final String formula;
  final String confidence;

  const OneRMResult({
    required this.value,
    required this.formula,
    required this.confidence,
  });
}

/// Calculation utilities for strength training metrics
class Calculations {
  /// Calculate estimated 1RM using hybrid approach
  /// - Epley formula for reps <= 10
  /// - Brzycki formula for reps > 10
  static OneRMResult calculate1RM(double weight, int reps, {double? rpe}) {
    if (weight <= 0 || reps <= 0) {
      return const OneRMResult(value: 0, formula: 'none', confidence: 'low');
    }

    if (reps == 1) {
      return OneRMResult(
        value: weight,
        formula: 'direct',
        confidence: rpe == 10 ? 'high' : 'medium',
      );
    }

    double base1RM;
    String formula;

    if (reps <= 10) {
      // Epley formula: 1RM = w × (1 + r/30)
      base1RM = weight * (1 + reps / OneRMConstants.epleyFactor);
      formula = 'epley';
    } else {
      // Brzycki formula: 1RM = w × 36 / (37 - r)
      final clampedReps = min(reps, 36);
      base1RM = weight * OneRMConstants.brzyckiNumerator /
          (OneRMConstants.brzyckiDenominator - clampedReps);
      formula = 'brzycki';
    }

    // RPE adjustment
    if (rpe != null && rpe > 0 && rpe < 10) {
      final rpeFactor = 1 + (10 - rpe) * OneRMConstants.rpeAdjustmentFactor;
      base1RM *= rpeFactor;
    }

    // Determine confidence
    String confidence;
    if (reps <= 5 && (rpe == null || rpe >= 8)) {
      confidence = 'high';
    } else if (reps <= 10) {
      confidence = 'medium';
    } else {
      confidence = 'low';
    }

    return OneRMResult(
      value: (base1RM * 10).roundToDouble() / 10,
      formula: formula,
      confidence: confidence,
    );
  }

  /// Calculate volume for a set
  /// For unilateral exercises, volume = weight × 2 × reps
  static double calculateVolume(double weight, int reps, {bool isUnilateral = false}) {
    if (isUnilateral) {
      return weight * 2 * reps;
    }
    return weight * reps;
  }

  /// Round weight to nearest increment
  static double roundToIncrement(double weight, double increment) {
    return (weight / increment).round() * increment;
  }

  /// Calculate suggested progressive overload weight
  static double suggestProgressiveWeight(
    double lastWeight, {
    double progressRate = ProgressionDefaults.rate,
    double increment = WeightIncrements.kg,
  }) {
    final suggested = lastWeight * (1 + progressRate);
    final rounded = (suggested / increment).ceil() * increment;

    // Cap at max single session increase
    final maxIncrease = lastWeight * (1 + ProgressionDefaults.maxSingleSessionIncrease);
    return min(rounded, maxIncrease);
  }

  /// Convert RPE to percentage of 1RM
  static double rpeToPercentage(double rpe) {
    // RPE 10 = 100%, RPE 9 = ~96%, etc.
    return 1 - (10 - rpe) * 0.04;
  }

  /// Calculate plates needed for target weight
  static List<PlateResult> calculatePlates(
    double targetWeight,
    double barWeight,
    List<PlateConfig> availablePlates,
  ) {
    if (targetWeight < barWeight) {
      return [];
    }

    final weightPerSide = (targetWeight - barWeight) / 2;
    final sortedPlates = List<PlateConfig>.from(availablePlates)
      ..sort((a, b) => b.weight.compareTo(a.weight));

    final result = <PlateResult>[];
    var remaining = weightPerSide;

    for (final plate in sortedPlates) {
      final maxPerSide = plate.quantity ~/ 2;
      final quantityNeeded = (remaining / plate.weight).floor();
      final quantityToUse = min(quantityNeeded, maxPerSide);

      if (quantityToUse > 0) {
        result.add(PlateResult(
          weight: plate.weight,
          quantity: quantityToUse,
          color: plate.color,
        ));
        remaining -= plate.weight * quantityToUse;
      }
    }

    return result;
  }

  /// Format weight for display
  static String formatWeight(double weight, {String unit = 'kg'}) {
    if (weight == weight.roundToDouble()) {
      return '${weight.toInt()} $unit';
    }
    return '${weight.toStringAsFixed(1)} $unit';
  }

  /// Format duration in seconds to MM:SS
  static String formatDuration(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(1, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  /// Format volume (large numbers)
  static String formatVolume(double volume) {
    if (volume >= 1000) {
      return '${(volume / 1000).toStringAsFixed(1)}t';
    }
    return '${volume.toInt()} kg';
  }
}

/// Configuration for a plate
class PlateConfig {
  final double weight;
  final int quantity;
  final String? color;

  const PlateConfig({
    required this.weight,
    required this.quantity,
    this.color,
  });
}

/// Result of plate calculation
class PlateResult {
  final double weight;
  final int quantity;
  final String? color;

  const PlateResult({
    required this.weight,
    required this.quantity,
    this.color,
  });
}

/// Standard plate configuration (kg)
const standardPlatesKg = [
  PlateConfig(weight: 25, quantity: 2, color: '#FF0000'),
  PlateConfig(weight: 20, quantity: 4, color: '#0000FF'),
  PlateConfig(weight: 15, quantity: 2, color: '#FFFF00'),
  PlateConfig(weight: 10, quantity: 4, color: '#00FF00'),
  PlateConfig(weight: 5, quantity: 4, color: '#FFFFFF'),
  PlateConfig(weight: 2.5, quantity: 4, color: '#000000'),
  PlateConfig(weight: 1.25, quantity: 4, color: '#808080'),
];
