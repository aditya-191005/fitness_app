import 'dart:convert';
import 'package:http/http.dart' as http;

class OpenFoodService {
  static const String searchBaseUrl = "https://world.openfoodfacts.org/cgi";
  static const String productBaseUrl = "https://world.openfoodfacts.org/api/v0";

  Future<Map<String, dynamic>?> getProductByBarcode(String barcode) async {
    try {
      final response = await http.get(Uri.parse("$productBaseUrl/product/$barcode.json"));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 1) {
          return _parseProductData(data['product']);
        }
      }
    } catch (e) {
      print("Open Food Barcode Error: $e");
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> searchPackagedFood(String query) async {
    try {
      final response = await http.get(Uri.parse("$searchBaseUrl/search.pl?search_terms=$query&json=1"));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final products = data['products'] as List;
        return products
          .map((p) => _parseProductData(p))
          .where((p) => p != null)
          .cast<Map<String, dynamic>>()
          .toList();
      }
    } catch (e) {
      print("Open Food Search Error: $e");
    }
    return [];
  }

  Map<String, dynamic>? _parseProductData(dynamic p) {
    try {
      final nutriments = p['nutriments'];
      if (nutriments == null) return null;

      // Extract per 100g/ml
      final calories = nutriments['energy-kcal_100g'] ?? nutriments['energy-kcal'];
      final protein = nutriments['proteins_100g'] ?? nutriments['proteins'];
      final carbs = nutriments['carbohydrates_100g'] ?? nutriments['carbohydrates'];
      final fats = nutriments['fat_100g'] ?? nutriments['fat'];

      if (calories == null || calories == 0) return null;

      return {
        'id': p['_id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
        'name': p['product_name'] ?? 'Unknown Package',
        'brand': p['brands'] ?? 'Generic',
        'calories': (calories as num).round(),
        'protein': (protein as num?)?.toDouble() ?? 0.0,
        'carbs': (carbs as num?)?.toDouble() ?? 0.0,
        'fats': (fats as num?)?.toDouble() ?? 0.0,
        'quantity': 100.0, // Default to 100g for base unit
        'unit': p['serving_quantity_unit'] ?? 'g',
        'image': p['image_front_small_url'] ?? p['image_url'],
        'source': 'Open Food Facts',
        'isPackaged': true,
      };
    } catch (e) {
      return null;
    }
  }
}
