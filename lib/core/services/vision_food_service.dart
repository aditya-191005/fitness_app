import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:convert';

class VisionFoodService {
  final String apiKey = "YOUR_GEMINI_API_KEY"; // Replace with real key
  late final GenerativeModel _model;

  VisionFoodService() {
    _model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: apiKey);
  }

  Future<Map<String, dynamic>?> analyzeFoodImage(String imagePath) async {
    try {
      final imageBytes = await File(imagePath).readAsBytes();
      final content = [
        Content.multi([
          TextPart("""
            Analyze this food image. Identify the items and estimate portions.
            Return ONLY a JSON object with:
            {
              "name": "Food Name",
              "items": [{"name": "item", "quantity": "100g", "calories": 150, "protein": 5, "carbs": 20, "fats": 4}],
              "totalCalories": 250,
              "confidence": 0.95
            }
            If not food, return {"error": "not food"}.
          """),
          DataPart('image/jpeg', imageBytes),
        ])
      ];

      final response = await _model.generateContent(content);
      final jsonStr = response.text?.replaceAll('```json', '').replaceAll('```', '').trim();
      if (jsonStr != null) {
        return jsonDecode(jsonStr);
      }
    } catch (e) {
      print("Vision AI Error: $e");
    }
    return null;
  }
}
