import '../../core/providers/fitness_provider.dart';

class InsightMessage {
  final String text;
  final bool isPositive;
  final String icon;

  InsightMessage(this.text, this.isPositive, this.icon);
}

class InsightsEngine {
  static List<InsightMessage> getDailyInsights(FitnessProvider fitness) {
    List<InsightMessage> insights = [];

    // 1. Protein Insight
    if (fitness.protein < 50) {
      insights.add(InsightMessage("Your protein intake is low today. Try adding eggs or dal to your next meal.", false, "🥚"));
    } else if (fitness.protein > 100) {
      insights.add(InsightMessage("Great job on protein! This helps in muscle recovery.", true, "💪"));
    }

    // 2. Net Calories Insight
    int net = fitness.caloriesConsumed - fitness.caloriesBurned;
    if (net < 0) {
      insights.add(InsightMessage("You are in a calorie deficit! Great for weight loss.", true, "📉"));
    } else if (net > 500) {
      insights.add(InsightMessage("High calorie surplus today. Consider a quick walk to balance it out.", false, "🚶"));
    }

    // 3. Heart Rate Insight
    if (fitness.monthlyHeartRate.isNotEmpty) {
       int lastHR = fitness.monthlyHeartRate.values.last;
       if (lastHR > 90) {
         insights.add(InsightMessage("Resting heart rate seems a bit high. Take some deep breaths.", false, "🧘"));
       }
    }

    // 4. Steps Insight
    if (fitness.steps >= fitness.stepGoal) {
      insights.add(InsightMessage("Daily step goal reached! You're crushing it.", true, "🏆"));
    } else if (fitness.steps < 2000 && DateTime.now().hour > 12) {
      insights.add(InsightMessage("You've been quite sedentary. A 10-min stroll could refresh you.", false, "⌚"));
    }

    return insights;
  }
}
