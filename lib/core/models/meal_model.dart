class FoodItem {
  final String id;
  final String name;
  final double quantity; // grams
  final int calories;
  final double protein;
  final double carbs;
  final double fats;

  FoodItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
  });

  FoodItem copyWith({
    String? name,
    double? quantity,
    int? calories,
    double? protein,
    double? carbs,
    double? fats,
  }) {
    return FoodItem(
      id: id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fats: fats ?? this.fats,
    );
  }
}

class Meal {
  final String id;
  final String title; // Breakfast, Lunch, etc.
  final List<FoodItem> foodItems;
  final String time;
  final String emoji;
  bool isCompleted;

  int get calories => foodItems.fold(0, (sum, item) => sum + item.calories);
  double get protein => foodItems.fold(0, (sum, item) => sum + item.protein);
  double get carbs => foodItems.fold(0, (sum, item) => sum + item.carbs);
  double get fats => foodItems.fold(0, (sum, item) => sum + item.fats);

  Meal({
    required this.id,
    required this.title,
    required this.foodItems,
    required this.time,
    required this.emoji,
    this.isCompleted = false,
  });

  Meal copyWith({List<FoodItem>? foodItems, bool? isCompleted, String? time}) {
    return Meal(
      id: id,
      title: title,
      foodItems: foodItems ?? this.foodItems,
      time: time ?? this.time,
      emoji: emoji,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}
