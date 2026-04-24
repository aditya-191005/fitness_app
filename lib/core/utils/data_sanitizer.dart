class DataSanitizer {
  static const int maxSteps = 100000;
  static const int minHeartRate = 40;
  static const int maxHeartRate = 220;
  static const int maxCalories = 10000;
  static const int intOverflow = 2147483647;

  /// Sanitizes step count.
  /// Returns 0 if value is invalid, overflowed, or out of reasonable range.
  static int sanitizeSteps(dynamic value) {
    if (value == null) return 0;
    if (value is! num) return 0;
    if (value.isNaN) return 0;
    
    int steps = value.toInt();
    if (steps == intOverflow) return 0;
    if (steps <= 0 || steps > maxSteps) return 0;
    
    return steps;
  }

  /// Sanitizes heart rate.
  /// Returns null if value is invalid, overflowed, or out of reasonable range.
  static int? sanitizeHeartRate(dynamic value) {
    if (value == null) return null;
    if (value is! num) return null;
    if (value.isNaN) return null;

    int bpm = value.toInt();
    if (bpm == intOverflow) return null;
    if (bpm < minHeartRate || bpm > maxHeartRate) return null;

    return bpm;
  }

  /// Sanitizes calorie values.
  /// Returns 0 if value is invalid, overflowed, or out of reasonable range.
  static int sanitizeCalories(dynamic value) {
    if (value == null) return 0;
    if (value is! num) return 0;
    if (value.isNaN) return 0;

    int kcal = value.toInt();
    if (kcal == intOverflow) return 0;
    if (kcal < 0 || kcal > maxCalories) return 0;

    return kcal;
  }

  /// Sanitizes floating point metrics (distance, protein, etc).
  static double sanitizeDouble(dynamic value, {double max = 100000.0}) {
    if (value == null) return 0.0;
    if (value is! num) return 0.0;
    if (value.isNaN) return 0.0;

    double val = value.toDouble();
    if (val < 0 || val > max) return 0.0;
    
    return val;
  }
}
