import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../../core/res/app_colors.dart';
import '../../../../core/providers/fitness_provider.dart';
import '../../../../core/models/meal_model.dart';
import '../../../onboarding/presentation/bloc/onboarding_provider.dart';
import 'food_log_screen.dart';
import '../widgets/diet_components.dart';
import '../../../../core/services/vision_food_service.dart';
import '../../../../core/widgets/premium_refresh_indicator.dart';

class DietScreen extends StatefulWidget {
  const DietScreen({super.key});

  @override
  State<DietScreen> createState() => _DietScreenState();
}

class _DietScreenState extends State<DietScreen> {
  final ImagePicker _picker = ImagePicker();
  final VisionFoodService _visionService = VisionFoodService();

  @override
  Widget build(BuildContext context) {
    final fitness = context.watch<FitnessProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: PremiumRefreshIndicator(
          onRefresh: () => fitness.refreshSteps(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Daily Nutrition",
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 28, fontWeight: FontWeight.bold),
                    ),
                    _buildScanButton(),
                  ],
                ).animate().fadeIn().slideY(begin: -0.1),
                
                const SizedBox(height: 24),

                // Overview Card
                PremiumDietSummaryCard(
                  consumed: fitness.caloriesConsumed,
                  target: fitness.targetCalories,
                  p: fitness.protein,
                  c: fitness.carbs,
                  f: fitness.fats,
                ).animate().fadeIn(delay: 200.ms).scale(begin: const Offset(0.95, 0.95)),

                const SizedBox(height: 32),

                // Meals Section
                const Text(
                  "MEALS",
                  style: TextStyle(color: AppColors.textTertiary, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                ),
                const SizedBox(height: 16),

                ...fitness.dailyMeals.map((meal) => MealGroupCard(
                  meal: meal,
                  onEditMeal: () => _openEditMealFlow(meal),
                ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.05)),

                const SizedBox(height: 100), // Bottom padding
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScanButton() {
    return Consumer<OnboardingProvider>(
      builder: (context, provider, child) {
        return GestureDetector(
          onTap: () {
            if (provider.isPremium) {
              _showScanOptions();
            } else {
              _showPremiumUpgradeDialog();
            }
          },
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryIndigo.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primaryIndigo.withOpacity(0.2)),
            ),
            child: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primaryIndigo, size: 24),
          ),
        );
      },
    );
  }

  void _showPremiumUpgradeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Premium Feature", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.stars_rounded, color: Colors.amber, size: 64).animate().scale(),
            const SizedBox(height: 16),
            const Text(
              "Experience AI Food Analysis and instant scanning by upgrading to Premium.",
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("NOT NOW", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4))),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<OnboardingProvider>().togglePremium(true);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Welcome to Premium! Feature unlocked."), backgroundColor: Colors.amber, behavior: SnackBarBehavior.floating),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryIndigo,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("UPGRADE NOW"),
          ),
        ],
      ),
    );
  }

  void _showScanOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1), borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Text("Analyze Food", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            _buildOptionTile(Icons.camera_alt_rounded, "Scan with Camera", "Capture food for instant recognition", () => _handleImageSource(ImageSource.camera)),
            const SizedBox(height: 12),
            _buildOptionTile(Icons.image_rounded, "Upload from Gallery", "Select a photo from your gallery", () => _handleImageSource(ImageSource.gallery)),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionTile(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
      ),
      title: Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      tileColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.02),
    );
  }

  Future<void> _handleImageSource(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source);
    if (image != null) {
      _analyzeFoodWithAI(image.path);
    }
  }

  void _analyzeFoodWithAI(String path) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(24)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primaryIndigo),
              const SizedBox(height: 24),
              const Text("AI is analyzing your plate...", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text("Using Gemini 1.5 Flash", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 10)),
            ],
          ),
        ),
      ),
    );

    final result = await _visionService.analyzeFoodImage(path);
    if (!mounted) return;
    Navigator.pop(context);

    if (result != null && result['error'] == null) {
      final items = result['items'] as List;
      for (var item in items) {
        context.read<FitnessProvider>().addFoodToMeal(
          "Lunch", // Default to Lunch for simplicity or show a picker
          FoodItem(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            name: item['name'],
            quantity: 100, // Normalized
            calories: item['calories'],
            protein: (item['protein'] as num).toDouble(),
            carbs: (item['carbs'] as num).toDouble(),
            fats: (item['fats'] as num).toDouble(),
          ),
        );
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("AI detected: ${result['name']} (${result['totalCalories']} kcal)"),
          backgroundColor: AppColors.accentGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("AI couldn't identify food in this image."), backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating),
      );
    }
  }

  void _openEditMealFlow(Meal meal, {String? autoAdd}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FoodLogScreen(mealType: meal.title),
      ),
    );
  }
}

class EditMealScreen extends StatefulWidget {
  final Meal meal;
  final String? prefillFoodName;

  const EditMealScreen({super.key, required this.meal, this.prefillFoodName});

  @override
  State<EditMealScreen> createState() => _EditMealScreenState();
}

class _EditMealScreenState extends State<EditMealScreen> {
  late Meal _editingMeal;
  final _foodNameController = TextEditingController();
  final _qtyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _editingMeal = widget.meal;
    if (widget.prefillFoodName != null) {
      // Simulate adding a found item
      WidgetsBinding.instance.addPostFrameCallback((_) {
         _showAddFoodDialog(prefill: widget.prefillFoodName);
      });
    }
  }

  void _save() {
    context.read<FitnessProvider>().updateMeal(_editingMeal);
    Navigator.pop(context);
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              surface: theme.cardColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        final now = DateTime.now();
        final dt = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
        _editingMeal = _editingMeal.copyWith(time: DateFormat('hh:mm a').format(dt));
      });
    }
  }

  void _addFood(FoodItem item) {
    setState(() {
      _editingMeal = _editingMeal.copyWith(foodItems: List.from(_editingMeal.foodItems)..add(item));
    });
  }

  void _removeFood(String id) {
    setState(() {
      _editingMeal = _editingMeal.copyWith(foodItems: List.from(_editingMeal.foodItems)..removeWhere((f) => f.id == id));
    });
  }

  void _updateFood(FoodItem updated) {
    setState(() {
      final items = List<FoodItem>.from(_editingMeal.foodItems);
      final idx = items.indexWhere((f) => f.id == updated.id);
      if (idx != -1) {
        items[idx] = updated;
        _editingMeal = _editingMeal.copyWith(foodItems: items);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text("Edit ${_editingMeal.title}", style: const TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text("SAVE", style: TextStyle(color: AppColors.primaryIndigo, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Time Section
            const Text("MEAL TIME", style: TextStyle(color: AppColors.textTertiary, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05), borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    const Icon(Icons.access_time_rounded, color: AppColors.primaryIndigo, size: 20),
                    const SizedBox(width: 12),
                    Text(_editingMeal.time, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Items Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("FOOD ITEMS", style: TextStyle(color: AppColors.textTertiary, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                TextButton.icon(
                  onPressed: () => _showAddFoodDialog(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text("Add Food", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(foregroundColor: AppColors.primaryIndigo),
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            if (_editingMeal.foodItems.isEmpty)
              _buildEmptyItems()
            else
              ..._editingMeal.foodItems.map((item) => _buildEditableFoodItem(item)),
              
            const SizedBox(height: 40),
            
            // Summary
            _buildNutritionSummary(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyItems() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.02), borderRadius: BorderRadius.circular(24), border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05))),
      child: Column(
        children: [
          Icon(Icons.no_food_rounded, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05), size: 48),
          const SizedBox(height: 16),
          const Text("No items added to this meal", style: TextStyle(color: AppColors.textTertiary, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildEditableFoodItem(FoodItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03), borderRadius: BorderRadius.circular(20), border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                Text("${item.quantity.round()}g • ${item.calories} kcal • P: ${item.protein.toStringAsFixed(1)}g C: ${item.carbs.toStringAsFixed(1)}g F: ${item.fats.toStringAsFixed(1)}g", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 11)),
              ],
            ),
          ),
          IconButton(onPressed: () => _showAddFoodDialog(existing: item), icon: Icon(Icons.edit_outlined, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), size: 20)),
          IconButton(onPressed: () => _removeFood(item.id), icon: Icon(Icons.delete_outline_rounded, color: Colors.redAccent.withOpacity(0.5), size: 20)),
        ],
      ),
    ).animate().fadeIn().slideX(begin: 0.05);
  }

  Widget _buildNutritionSummary() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primaryIndigo.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primaryIndigo.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Meal Summary", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
              Text("${_editingMeal.calories} kcal", style: const TextStyle(color: AppColors.primaryIndigo, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _macroBubble("Protein", "${_editingMeal.protein.toStringAsFixed(1)}g", Colors.blueAccent),
              _macroBubble("Carbs", "${_editingMeal.carbs.toStringAsFixed(1)}g", AppColors.accentGreen),
              _macroBubble("Fats", "${_editingMeal.fats.toStringAsFixed(1)}g", Colors.orange),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroBubble(String label, String val, Color color) {
    return Column(
      children: [
        Text(val, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(color: AppColors.textTertiary, fontSize: 10, fontWeight: FontWeight.w500)),
      ],
    );
  }

  void _showAddFoodDialog({FoodItem? existing, String? prefill}) {
    _foodNameController.text = existing?.name ?? prefill ?? "";
    _qtyController.text = existing?.quantity.toInt().toString() ?? "100";

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final double q = double.tryParse(_qtyController.text) ?? 0;
          final int kcal = (150 * q / 100).toInt();
          
          return AlertDialog(
            backgroundColor: Theme.of(context).dialogTheme.backgroundColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(existing == null ? "Add Food" : "Edit Food", style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _foodNameController,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                  decoration: const InputDecoration(hintText: "Food Name", hintStyle: TextStyle(color: AppColors.textHint)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _qtyController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                  onChanged: (v) => setDialogState((){}),
                  decoration: const InputDecoration(hintText: "Quantity (grams)", hintStyle: TextStyle(color: AppColors.textHint)),
                ),
                const SizedBox(height: 24),
                Text("Est: $kcal kcal", style: const TextStyle(color: AppColors.primaryIndigo, fontWeight: FontWeight.bold)),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text("CANCEL", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)))),
              TextButton(
                onPressed: () {
                  final food = FoodItem(
                    id: existing?.id ?? DateTime.now().toString(),
                    name: _foodNameController.text,
                    quantity: q,
                    calories: kcal,
                    protein: (10 * q / 100),
                    carbs: (20 * q / 100),
                    fats: (5 * q / 100),
                  );
                  if (existing == null) _addFood(food);
                  else _updateFood(food);
                  Navigator.pop(context);
                },
                child: const Text("DONE", style: TextStyle(color: AppColors.primaryIndigo, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        }
      ),
    );
  }
}
