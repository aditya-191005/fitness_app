enum ActivityLevel {
  sedentary,
  light,
  moderate,
  active,
}

class CalorieService {
  static double calculateBMR({
    required double weight, // in kg
    required double height, // in cm
    required int age,
    required bool isMale,
  }) {
    if (isMale) {
      return 10 * weight + 6.25 * height - 5 * age + 5;
    } else {
      return 10 * weight + 6.25 * height - 5 * age - 161;
    }
  }

  static double calculateMaintenance({
    required double bmr,
    required String activityLevel,
  }) {
    double multiplier;
    switch (activityLevel.toLowerCase()) {
      case 'sedentary':
        multiplier = 1.2;
        break;
      case 'light':
        multiplier = 1.375;
        break;
      case 'moderate':
        multiplier = 1.55;
        break;
      case 'active':
        multiplier = 1.725;
        break;
      default:
        multiplier = 1.2;
    }
    return bmr * multiplier;
  }

  static int calculateTargetCalories({
    required double maintenance,
    required double currentWeight,
    required double targetWeight,
  }) {
    if (targetWeight < currentWeight) {
      return (maintenance - 500).round();
    } else if (targetWeight > currentWeight) {
      return (maintenance + 400).round(); // Surplus 300-500
    } else {
      return maintenance.round();
    }
  }

  static int calculateCaloriesFromSteps(int steps) {
    if (steps < 0) return 0;
    return (steps * 0.04).round();
  }

  static double calculateDistanceFromSteps(int steps) {
    if (steps < 0) return 0.0;
    // Average step length is ~0.762 meters
    double meters = steps * 0.762;
    return meters / 1000.0; // Return in km
  }
}
