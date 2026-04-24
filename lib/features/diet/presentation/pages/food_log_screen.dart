import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/fitness_provider.dart';
import '../../../../core/services/nutrition_service.dart';
import '../../../../core/models/meal_model.dart';
import '../../../../core/res/app_colors.dart';
import 'barcode_scanner_screen.dart';

class FoodLogScreen extends StatefulWidget {
  final String mealType;
  const FoodLogScreen({super.key, required this.mealType});

  @override
  State<FoodLogScreen> createState() => _FoodLogScreenState();
}

class _FoodLogScreenState extends State<FoodLogScreen> {
  final TextEditingController _searchController = TextEditingController();
  final NutritionService _nutritionService = NutritionService();
  
  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoading = false;
  Timer? _debounce;

  final List<String> _suggestions = ["Roti", "Dal", "Rice", "Milk", "Egg", "Chicken"];

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.isNotEmpty) _performSearch(query);
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isLoading = true);
    // Determine if it's natural language (contains spaces/numbers) or simple search
    List<Map<String, dynamic>> results;
    if (query.contains(' ') || RegExp(r'\d').hasMatch(query)) {
      results = await _nutritionService.parseNaturalLanguage(query);
    } else {
      results = await _nutritionService.searchFood(query);
    }
    
    setState(() {
      _searchResults = results;
      _isLoading = false;
    });
  }

  void _startBarcodeScan() async {
     final String? barcode = await Navigator.push(
       context,
       MaterialPageRoute(builder: (context) => const BarcodeScannerScreen()),
     );
     
     if (barcode != null) {
       setState(() => _isLoading = true);
       final product = await _nutritionService.fetchByBarcode(barcode);
       if (product != null) {
         setState(() {
           _searchResults = [product];
           _isLoading = false;
         });
       } else {
         setState(() => _isLoading = false);
         ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text("No nutrition data found for this barcode."), backgroundColor: Colors.orangeAccent),
         );
       }
     }
  }

  void _addFoodWithQuantity(Map<String, dynamic> food) {
    final TextEditingController qtyController = TextEditingController(
      text: (food['quantity'] ?? 100).toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text("Add ${food['name']}", style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("How much are you having?", style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 16),
            TextField(
              controller: qtyController,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                suffixText: "grams",
                hintText: "Enter amount",
                filled: true,
                fillColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text("CANCEL", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)))),
          ElevatedButton(
            onPressed: () {
              final double newQty = double.tryParse(qtyController.text) ?? (food['quantity'] ?? 100).toDouble();
              final double ratio = newQty / (food['quantity'] ?? 100).toDouble();
              
              final item = FoodItem(
                id: food['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
                name: food['name'],
                quantity: newQty,
                calories: ((food['calories'] ?? 0) * ratio).toInt(),
                protein: (food['protein'] ?? 0.0).toDouble() * ratio,
                carbs: (food['carbs'] ?? 0.0).toDouble() * ratio,
                fats: (food['fats'] ?? 0.0).toDouble() * ratio,
              );
              
              context.read<FitnessProvider>().addFoodToMeal(widget.mealType, item);
              Navigator.pop(context);
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Added ${item.name} to ${widget.mealType}"),
                  backgroundColor: AppColors.accentGreen,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              _searchController.clear();
              setState(() => _searchResults = []);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryIndigo, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text("ADD TO MEAL", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: Text("Log ${widget.mealType}"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildSearchBox(),
          if (_searchResults.isEmpty && !_isLoading) _buildSuggestions(),
          if (_isLoading) const Expanded(child: Center(child: CircularProgressIndicator())),
          if (_searchResults.isNotEmpty) _buildResultsList(),
        ],
      ),
    );
  }

  Widget _buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.primaryIndigo.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: const InputDecoration(
                  hintText: "Try '2 roti and dal' or search food...",
                  border: InputBorder.none,
                  icon: Icon(Icons.search_rounded, color: AppColors.primaryIndigo),
                ),
                onSubmitted: _performSearch,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primaryIndigo),
              onPressed: _startBarcodeScan,
            ),
          ],
        ),
      ),
    ).animate().fadeIn().slideY(begin: -0.2);
  }

  Widget _buildSuggestions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Text("QUICK ADD SUGGESTIONS", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12)),
        ),
        SizedBox(
          height: 50,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _suggestions.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ActionChip(
                label: Text(_suggestions[i]),
                onPressed: () {
                  _searchController.text = _suggestions[i];
                  _performSearch(_suggestions[i]);
                },
                backgroundColor: AppColors.primaryIndigo.withOpacity(0.1),
                side: BorderSide.none,
                labelStyle: const TextStyle(color: AppColors.primaryIndigo, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms);
  }

  Widget _buildResultsList() {
    return Expanded(
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _searchResults.length,
        itemBuilder: (context, i) {
          final food = _searchResults[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(food['name'].toString().toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                          if (food['source'] == 'Open Food Facts')
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                              child: const Text("PACKAGED", style: TextStyle(color: Colors.blueAccent, fontSize: 8, fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text("${food['brand'] ?? ''} • ${food['quantity'] ?? 1} ${food['unit'] ?? 'portion'}", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _smallMacro("P", "${(food['protein'] ?? 0.0).toDouble().toStringAsFixed(1)}g", Colors.blue),
                          const SizedBox(width: 12),
                          _smallMacro("C", "${(food['carbs'] ?? 0.0).toDouble().toStringAsFixed(1)}g", Colors.orange),
                          const SizedBox(width: 12),
                          _smallMacro("F", "${(food['fats'] ?? 0.0).toDouble().toStringAsFixed(1)}g", Colors.red),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text("${food['calories']} kcal", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primaryIndigo)),
                    const SizedBox(height: 8),
                    IconButton.filled(
                      onPressed: () => _addFoodWithQuantity(food),
                      icon: const Icon(Icons.add_rounded),
                      style: IconButton.styleFrom(backgroundColor: AppColors.accentGreen),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _smallMacro(String label, String val, Color color) {
    return Row(
      children: [
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
        const SizedBox(width: 4),
        Text(val, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}
