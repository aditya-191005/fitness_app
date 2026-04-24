import 'dart:convert';
import 'package:http/http.dart' as http;
import 'database_service.dart';
import 'open_food_service.dart';

class NutritionService {
  static const String appId = "YOUR_APP_ID"; // Replace with real ID
  static const String appKey = "YOUR_APP_KEY"; // Replace with real Key
  static const String baseUrl = "https://trackapi.nutritionix.com/v2";

  final DatabaseService _db = DatabaseService();
  final OpenFoodService _openFood = OpenFoodService();

  Future<List<Map<String, dynamic>>> searchFood(String query) async {
    // 1. Try local DB first (Fastest + Indian Food)
    final localResults = await _db.searchLocalFood(query);
    
    // 2. Try Open Food Facts (Packaged Foods)
    final openFoodResults = await _openFood.searchPackagedFood(query);
    
    return [...localResults, ...openFoodResults];
  }

  Future<Map<String, dynamic>?> fetchByBarcode(String barcode) async {
    return await _openFood.getProductByBarcode(barcode);
  }

  Future<List<Map<String, dynamic>>> parseNaturalLanguage(String query) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/natural/nutrients"),
        headers: {
          'Content-Type': 'application/json',
          'x-app-id': appId,
          'x-app-key': appKey,
          'x-remote-user-id': '0',
        },
        body: jsonEncode({"query": query}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final foods = data['foods'] as List;
        return foods.map((food) => {
          'name': food['food_name'],
          'calories': (food['nf_calories'] as num).round(),
          'protein': (food['nf_protein'] as num).toDouble(),
          'carbs': (food['nf_total_carbohydrate'] as num).toDouble(),
          'fats': (food['nf_total_fat'] as num).toDouble(),
          'quantity': (food['serving_qty'] as num).toDouble(),
          'unit': food['serving_unit'],
        }).toList();
      }
    } catch (e) {
      print("NLP API Error: $e");
    }
    
    // Fallback to local keyword matching if API fails
    return _manualLocalFallback(query);
  }

  Future<List<Map<String, dynamic>>> _manualLocalFallback(String text) async {
    final words = text.toLowerCase().split(' ');
    List<Map<String, dynamic>> results = [];
    
    // Simple heuristic: "2 roti"
    int qty = 1;
    for (var word in words) {
      if (int.tryParse(word) != null) qty = int.parse(word);
      
      final matches = await _db.searchLocalFood(word);
      if (matches.isNotEmpty) {
        final food = matches.first;
        results.add({
          'name': food['name'],
          'calories': (food['calories'] as int) * qty,
          'protein': (food['protein'] as double) * qty,
          'carbs': (food['carbs'] as double) * qty,
          'fats': (food['fats'] as double) * qty,
          'quantity': qty.toDouble(),
          'unit': food['unit'],
        });
        qty = 1; // Reset for next item
      }
    }
    return results;
  }
}
