import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/step_service.dart';
import '../services/calorie_service.dart';
import '../data/step_repository.dart';
import '../models/meal_model.dart';
import '../models/step_record.dart';
import '../models/weight_record.dart';
import '../services/database_service.dart';
import '../../features/onboarding/presentation/bloc/onboarding_provider.dart';
import '../services/native_step_tracker.dart';
import '../services/sync_service.dart';
import '../services/permission_service.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import '../utils/data_sanitizer.dart';

class FitnessProvider extends ChangeNotifier with WidgetsBindingObserver {
  final StepService _stepService = StepService();
  final SyncService _syncService = SyncService();
  final PermissionService _permissionService = PermissionService();
  final StepRepository _stepRepository = StepRepository();
  final Completer<void> _initCompleter = Completer<void>();
  Future<void> get initialized => _initCompleter.future;

  int _steps = 0;
  int? _lastHeartRate;
  DateTime? _lastHeartRateTime;
  int _targetCalories = 2000;
  int _caloriesConsumed = 0;
  double _protein = 0;
  double _carbs = 0;
  double _fats = 0;
  int _stepGoal = 8000;
  
  Map<String, int> _monthlyConsumed = {};
  Map<String, int> _monthlyBurned = {};
  Map<String, int> _monthlySteps = {};
  Map<String, double> _monthlyDistance = {};
  Map<String, Map<int, int>> _allHourlySteps = {};
  Map<String, Map<int, double>> _allHourlyCalories = {};
  Map<String, int> _monthlyHeartRate = {};
  Map<String, List<int>> _allHeartRateRecords = {};
  Map<String, List<WeightRecord>> _allWeightRecords = {};
  
  int _streak = 0;
  int _maxStreak = 0;
  List<DateTime> _completedDays = [];
  
  bool _activityRecognitionStatus = false;
  bool _batteryOptimizationStatus = false;
  bool _autoStartStatus = false;

  bool get activityRecognitionStatus => _activityRecognitionStatus;
  bool get batteryOptimizationStatus => _batteryOptimizationStatus;
  bool get autoStartStatus => _autoStartStatus;

  int? get lastHeartRate => _lastHeartRate;
  DateTime? get lastHeartRateTime => _lastHeartRateTime;
  Map<String, int> get monthlyHeartRate => _monthlyHeartRate;
  Map<String, int> get monthlyConsumed => _monthlyConsumed;
  double get protein => _protein;
  double get carbs => _carbs;
  double get fats => _fats;
  Map<String, int> get monthlyBurned => _monthlyBurned;
  Map<String, int> get monthlySteps => _monthlySteps;
  Map<String, double> get monthlyDistance => _monthlyDistance;
  
  Map<int, int> get hourlySteps => _allHourlySteps[_formatDate(DateTime.now())] ?? {};
  Map<int, double> get hourlyCalories => _allHourlyCalories[_formatDate(DateTime.now())] ?? {};
  List<WeightRecord> get todayWeightRecords => _allWeightRecords[_formatDate(DateTime.now())] ?? [];
  
  Map<String, Map<int, int>> get allHourlySteps => _allHourlySteps;
  Map<String, Map<int, double>> get allHourlyCalories => _allHourlyCalories;
  Map<String, List<WeightRecord>> get allWeightRecords => _allWeightRecords;

  int get streak => _streak;
  int get maxStreak => _maxStreak;
  List<DateTime> get completedDays => _completedDays;
  
  bool _isStepTrackingEnabled = true;
  bool get isStepTrackingEnabled => _isStepTrackingEnabled;
  
  final DatabaseService _dbService = DatabaseService();

  Future<void> toggleStepTracking(bool enabled) async {
    _isStepTrackingEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('step_tracking_enabled', enabled);
    
    if (enabled) {
      await NativeStepTracker.startTracking();
    } else {
      await NativeStepTracker.stopTracking();
    }
    
    notifyListeners();
  }

  List<Meal> _dailyMeals = _getInitialMeals();
  
  static List<Meal> _getInitialMeals() => [
    Meal(
      id: '1',
      title: 'Breakfast',
      time: '08:30 AM',
      emoji: '🥣',
      foodItems: [],
      isCompleted: false,
    ),
    Meal(
      id: '2',
      title: 'Lunch',
      time: '01:00 PM',
      emoji: '🥗',
      foodItems: [],
    ),
    Meal(
      id: '3',
      title: 'Snack',
      time: '04:00 PM',
      emoji: '🍎',
      foodItems: [],
    ),
    Meal(
      id: '4',
      title: 'Dinner',
      time: '07:30 PM',
      emoji: '🐟',
      foodItems: [],
    ),
  ];
  
  int get steps => _steps;
  int get caloriesBurned => CalorieService.calculateCaloriesFromSteps(_steps);
  double get distance => CalorieService.calculateDistanceFromSteps(_steps);
  int get targetCalories => _targetCalories;
  int get caloriesConsumed => _caloriesConsumed;
  List<Meal> get dailyMeals => _dailyMeals;
  int get stepGoal => _stepGoal;

  Meal? get nextMeal {
    try {
      return _dailyMeals.firstWhere((meal) => !meal.isCompleted);
    } catch (e) {
      return null;
    }
  }

  int get completedMealsCount => _dailyMeals.where((m) => m.isCompleted).length;

  void _updateTotals() {
    _caloriesConsumed = _dailyMeals.fold(0, (sum, meal) => sum + meal.calories);
    _protein = _dailyMeals.fold(0, (sum, meal) => sum + meal.protein.toDouble());
    _carbs = _dailyMeals.fold(0, (sum, meal) => sum + meal.carbs.toDouble());
    _fats = _dailyMeals.fold(0, (sum, meal) => sum + meal.fats.toDouble());
    _saveConsumedToDb();
    
    // Update monthly maps synchronously for immediate UI feedback in charts
    final dateKey = _formatDate(DateTime.now());
    _monthlyConsumed[dateKey] = _caloriesConsumed;
    
    notifyListeners();
  }

  void addFoodItem(String mealId, String name, double quantity, int kcal, double p, double c, double f) {
    final index = _dailyMeals.indexWhere((m) => m.id == mealId);
    if (index != -1) {
      final newFood = FoodItem(
        id: const Uuid().v4(),
        name: name,
        quantity: quantity,
        calories: kcal,
        protein: p,
        carbs: c,
        fats: f,
      );
      final List<FoodItem> updatedFoods = List.from(_dailyMeals[index].foodItems)..add(newFood);
      _dailyMeals[index] = _dailyMeals[index].copyWith(foodItems: updatedFoods);
      _updateTotals();
    }
  }

  void removeFoodItem(String mealId, String foodId) {
    final index = _dailyMeals.indexWhere((m) => m.id == mealId);
    if (index != -1) {
      final List<FoodItem> updatedFoods = List.from(_dailyMeals[index].foodItems)
        ..removeWhere((f) => f.id == foodId);
      _dailyMeals[index] = _dailyMeals[index].copyWith(foodItems: updatedFoods);
      _updateTotals();
    }
  }

  void updateFoodItem(String mealId, FoodItem food) {
    final mIndex = _dailyMeals.indexWhere((m) => m.id == mealId);
    if (mIndex != -1) {
      final fIndex = _dailyMeals[mIndex].foodItems.indexWhere((f) => f.id == food.id);
      if (fIndex != -1) {
        final List<FoodItem> updatedFoods = List.from(_dailyMeals[mIndex].foodItems);
        updatedFoods[fIndex] = food;
        _dailyMeals[mIndex] = _dailyMeals[mIndex].copyWith(foodItems: updatedFoods);
        _updateTotals();
      }
    }
  }

  void updateMeal(Meal updatedMeal) {
    final index = _dailyMeals.indexWhere((m) => m.id == updatedMeal.id);
    if (index != -1) {
      _dailyMeals[index] = updatedMeal;
      _updateTotals();
    }
  }

  void completeMeal(String mealId) {
    final index = _dailyMeals.indexWhere((m) => m.id == mealId);
    if (index != -1 && !_dailyMeals[index].isCompleted) {
      _dailyMeals[index] = _dailyMeals[index].copyWith(isCompleted: true);
      _updateTotals();
    }
  }

  Future<void> logWeight(double weight) async {
    final now = DateTime.now();
    final dateKey = _formatDate(now);
    
    await _dbService.saveWeightRecord(weight, now);
    
    // Update live local state
    final records = _allWeightRecords[dateKey] ?? [];
    records.add(WeightRecord(weight: weight, timestamp: now));
    _allWeightRecords[dateKey] = records;
    
    notifyListeners();
  }

  void updateStepGoal(int goal) async {
    _stepGoal = goal;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('step_goal', goal);
    
    // Sync with native notification
    await NativeStepTracker.updateGoal(goal);
    
    notifyListeners();
  }

  FitnessProvider() {
    WidgetsBinding.instance.addObserver(this);
    
    // Listen for real-time step updates
    _stepService.onStepUpdate = (newSteps) async {
      debugPrint("StepUpdate Received: $newSteps | CurrentProviderSteps: $_steps");
      
      if (newSteps != _steps) {
        final now = DateTime.now();
        final dateKey = _formatDate(now);
        
        // Sync total steps
        _steps = newSteps;
        
        // Sync hourly distribution from service (Single source of truth)
        _allHourlySteps[dateKey] = Map.from(_stepService.hourlySteps);
        
        // Update history maps for daily charts
        _monthlySteps[dateKey] = newSteps;
        _monthlyBurned[dateKey] = CalorieService.calculateCaloriesFromSteps(newSteps);
        _monthlyDistance[dateKey] = CalorieService.calculateDistanceFromSteps(newSteps);
        
        await updateStreakLogic();
        await calculateStreaks();
        notifyListeners();
        updateWidget();
      }
    };

    _init();
  }

  Future<void> clearAllFitnessData() async {
    final prefs = await SharedPreferences.getInstance();
    
    // 1. Clear SharedPreferences
    await prefs.clear();
    
    // 2. Clear Database
    await _dbService.clearAllData();
    
    // 3. Reset local state
    _steps = 0;
    _lastHeartRate = null;
    _lastHeartRateTime = null;
    _caloriesConsumed = 0;
    _protein = 0;
    _carbs = 0;
    _fats = 0;
    _stepGoal = 8000;
    _monthlyConsumed = {};
    _monthlyBurned = {};
    _monthlySteps = {};
    _monthlyDistance = {};
    _allHourlySteps = {};
    _allHourlyCalories = {};
    _monthlyHeartRate = {};
    _allHeartRateRecords = {};
    _allWeightRecords = {};
    _streak = 0;
    _maxStreak = 0;
    _completedDays = [];
    _dailyMeals = _getInitialMeals();
    
    // 4. Reset services
    _stepService.resetBaseline();
    await NativeStepTracker.stopTracking();
    await HomeWidget.saveWidgetData('steps_baseline', null);
    await HomeWidget.saveWidgetData('current_steps', 0);

    notifyListeners();
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // First launch detection
      bool isFirstLaunch = prefs.getBool('is_first_launch') ?? true;
      if (isFirstLaunch) {
        debugPrint("First launch detected. Performing hard reset.");
        await clearAllFitnessData();
        await prefs.setBool('is_first_launch', false);
      }

      // Group 1: Independent baseline configurations
      await Future.wait([
        _loadStepGoal(),
        _stepService.initService(),
        updatePermissionStatuses(),
      ]);

      // Handle daily reset which depends on the above
      await _handleDailyReset();
      
      // Group 2: Parallel data loading
      await Future.wait([
        refreshSteps(), // includes calculateStreaks() and updateStreakLogic()
        _loadHistoricalData(),
        loadMonthlyStats(DateTime.now()),
      ]);

      // Non-blocking background tasks - these can run after the completer is called
      // but we start them now without awaiting
      checkBatteryOptimization();
      updateWidget();
      _syncService.syncOfflineData();
      
    } catch (e) {
      debugPrint("FitnessProvider Init Error: $e");
    } finally {
      if (!_initCompleter.isCompleted) {
        _initCompleter.complete();
      }
    }
  }

  Future<void> _loadStepGoal() async {
    final prefs = await SharedPreferences.getInstance();
    _stepGoal = prefs.getInt('step_goal') ?? 8000;
  }

  Future<void> _handleDailyReset() async {
    final prefs = await SharedPreferences.getInstance();
    final today = await _getNormalizedToday();
    final lastReset = prefs.getString('last_reset_date') ?? '';

    if (lastReset != today) {
      // It's a new day!
      await _resetDailyStats(today);
      await prefs.setString('last_reset_date', today);
    }
  }

  Future<String> _getNormalizedToday() async {
    // Robust Reset Strategy: Use server time if online, fallback to local
    DateTime now = await _syncService.getCurrentTime();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  Future<void> _resetDailyStats(String date) async {
     _steps = 0;
     _caloriesConsumed = 0;
     _protein = 0;
     _carbs = 0;
     _fats = 0;
     
     // Reset hourly steps in memory for the new day
     _allHourlySteps[date] = {};
     
     // Reset baseline in service
     _stepService.resetBaseline();
     
     // Re-initialize meals
     _dailyMeals = _getInitialMeals();
     
     _updateTotals();
     notifyListeners();
  }

  Future<void> checkBatteryOptimization() async {
    if (await Permission.ignoreBatteryOptimizations.isDenied) {
      // We can prompt the user here or show a banner in the UI
      print("Battery optimization is enabled. Tracking might be inconsistent.");
    }
  }

  Future<void> requestDisableBatteryOptimization() async {
    await Permission.ignoreBatteryOptimizations.request();
  }

  /// Manually triggers a step count refresh from the hardware sensor.
  Future<void> updatePermissionStatuses() async {
    _activityRecognitionStatus = await _permissionService.isActivityRecognitionGranted();
    _batteryOptimizationStatus = await _permissionService.isBatteryOptimizationDisabled();
    _notificationStatus = await _permissionService.isNotificationGranted();
    notifyListeners();
  }

  Future<void> requestNotificationPermission() async {
    await _permissionService.requestNotificationPermission();
    await updatePermissionStatuses();
  }

  Future<void> openAutoStartSettings() async {
    await _permissionService.openAppSettings();
  }

  Future<void> refreshSteps() async {
    final now = DateTime.now();
    final today = _formatDate(now);
    
    // 1. Fetch live count and distribution from sensor service (Single source of truth)
    final liveSteps = await _stepService.refreshStepCount();
    _steps = liveSteps;
    _allHourlySteps[today] = Map.from(_stepService.hourlySteps);

    // 2. Load other data from DB
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
    
    final weightFromDb = await _dbService.getWeightRecords(startOfToday, endOfToday);
    if (weightFromDb.isNotEmpty) {
      _allWeightRecords[today] = weightFromDb.map((e) => WeightRecord.fromMap(e)).toList();
    }
    
    final hrFromDb = await _dbService.getHeartRateRecords(startOfToday, endOfToday);
    if (hrFromDb.isNotEmpty) {
      _allHeartRateRecords[today] = hrFromDb.map((e) => DataSanitizer.sanitizeHeartRate(e['bpm']) ?? 0).where((bpm) => bpm > 0).toList();
      if (_allHeartRateRecords[today]!.isNotEmpty) {
        _lastHeartRate = _allHeartRateRecords[today]!.first; // DESC order, so first is most recent
        final timestampStr = hrFromDb.first['timestamp'] as String;
        _lastHeartRateTime = DateTime.parse(timestampStr);
      }
    } else {
      _lastHeartRate = null;
    }
    
    // 3. Update history maps
    _monthlySteps[today] = _steps;
    _monthlyBurned[today] = caloriesBurned;
    _monthlyDistance[today] = distance;
    
    await loadHeartRateStats(now);
    await loadDailyMeals(today); 
    await calculateStreaks();
    await updateStreakLogic();
    notifyListeners();
  }

  Future<void> updateStreakLogic() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    
    final todayStr = _formatDate(today);
    final yesterdayStr = _formatDate(yesterday);
    
    int currentStreak = prefs.getInt('current_streak') ?? 0;
    String lastCalcedDate = prefs.getString('last_streak_calc_date') ?? '';
    
    if (lastCalcedDate != todayStr) {
      // Logic: If user opened the app yesterday, increment. If they skipped, reset to 1.
      if (lastCalcedDate == yesterdayStr) {
        currentStreak++;
      } else if (lastCalcedDate == '') {
        // First time ever
        currentStreak = 1;
      } else {
        // Skip detected
        currentStreak = 1;
      }
      
      await prefs.setString('last_streak_calc_date', todayStr);
      _streak = currentStreak;
      if (_streak == 0) _streak = 1; // Ensure active session starts streak at 1
      await prefs.setInt('current_streak', _streak);
    } else {
      _streak = currentStreak;
      if (_streak == 0) _streak = 1;
    }
    
    // Max streak logic
    _maxStreak = prefs.getInt('max_streak') ?? 0;
    if (_streak > _maxStreak) {
      _maxStreak = _streak;
      await prefs.setInt('max_streak', _maxStreak);
    }
    
    notifyListeners();
  }

  Future<void> calculateStreaks() async {
    final allActivity = await _dbService.getAllActivity();
    Set<String> activeDateStrings = {};
    for (var record in allActivity) {
      // In engagement mode, any record in the DB means the user was active today.
      activeDateStrings.add(record['date'] as String);
    }
    
    final todayStr = _formatDate(DateTime.now());
    // Ensure today is included if streak has been calculated
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('last_streak_calc_date') == todayStr) {
      activeDateStrings.add(todayStr);
    }
    
    List<DateTime> activeDays = activeDateStrings.map((s) => DateTime.parse(s)).toList();
    activeDays.sort((a, b) => b.compareTo(a));
    _completedDays = activeDays;

    // Recalculate max streak from history to avoid stale/inflated values
    int calcMax = 0;
    int currentRun = 0;
    if (_completedDays.isNotEmpty) {
      DateTime lastDate = _completedDays.first;
      currentRun = 1;
      calcMax = 1;
      
      for (int i = 1; i < _completedDays.length; i++) {
        if (lastDate.difference(_completedDays[i]).inDays == 1) {
          currentRun++;
          if (currentRun > calcMax) calcMax = currentRun;
        } else {
          currentRun = 1;
        }
        lastDate = _completedDays[i];
      }
    }
    
    // We only update if the calculated max is less than the saved one (to fix inflation)
    // or if it's greater (to sync new streaks).
    final savedMax = prefs.getInt('max_streak') ?? 0;
    if (calcMax != savedMax) {
      _maxStreak = calcMax;
      await prefs.setInt('max_streak', _maxStreak);
    } else {
      _maxStreak = savedMax;
    }
    
    notifyListeners();
  }

  // Setters for profile data
  String? _profileImagePath;
  String? get profileImagePath => _profileImagePath;
  
  double get profileCompletionPercentage {
    int fields = 4;
    int filled = 0;
    if (_profileImagePath != null) filled++;
    return filled / fields;
  }

  // Permission Getters
  bool get isActivityRecognitionGranted => _activityRecognitionStatus;
  bool get isBatteryOptimizationEnabled => !_batteryOptimizationStatus;
  
  bool _notificationStatus = false;
  bool get isNotificationGranted => _notificationStatus;
  
  Future<void> requestActivityRecognitionPermission() async {
    await _permissionService.requestActivityRecognition();
    await updatePermissionStatuses();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> loadHeartRateStats(DateTime month) async {
    _monthlyHeartRate = await _dbService.getMonthlyHeartRate(month);
    notifyListeners();
  }

  Future<void> addHeartRateLog(int bpm) async {
    final sanitizedBpm = DataSanitizer.sanitizeHeartRate(bpm);
    if (sanitizedBpm == null) return;

    await _dbService.saveHeartRate(sanitizedBpm);
    _lastHeartRate = sanitizedBpm;
    _lastHeartRateTime = DateTime.now();
    await loadHeartRateStats(DateTime.now());
    notifyListeners();
  }

  Future<void> loadMonthlyStats(DateTime month) async {
    final activity = await _dbService.getMonthlyActivity(month);
    
    _monthlyConsumed = {};
    _monthlyBurned = {};
    _monthlySteps = {};
    _monthlyDistance = {};

    activity.forEach((date, stats) {
      _monthlyConsumed[date] = stats['consumed'] ?? 0;
      _monthlyBurned[date] = stats['burned'] ?? 0;
      _monthlySteps[date] = stats['steps'] ?? 0;
      _monthlyDistance[date] = (stats['distance'] ?? 0.0) as double;
      
      if (stats['hourly_steps'] != null) {
        try {
          Map<String, dynamic> decoded = jsonDecode(stats['hourly_steps']);
          _allHourlySteps[date] = decoded.map((k, v) => MapEntry(int.parse(k), DataSanitizer.sanitizeSteps(v)));
        } catch (e) {}
      }
    });

    // CRITICAL FIX: Ensure today's live data is reconstructed if missing from DB load
    final today = _formatDate(DateTime.now());
    if (month.year == DateTime.now().year && month.month == DateTime.now().month) {
      _monthlyConsumed[today] = _caloriesConsumed;
      _monthlyBurned[today] = caloriesBurned;
      _monthlySteps[today] = _steps;
      _monthlyDistance[today] = distance;
    }

    notifyListeners();
  }

  Future<void> _loadHistoricalData() async {
    final today = _formatDate(DateTime.now());
    final record = await _dbService.getSteps(today);
    if (record != null) {
       _steps = DataSanitizer.sanitizeSteps(record['steps']);
       notifyListeners();
    }
  }

  Future<void> loadDailyMeals(String date) async {
    final mealData = await _dbService.getDailyMeals(date);
    List<Meal> updatedMeals = _getInitialMeals();
    
    for (var record in mealData) {
      String type = record['meal_type'];
      List<dynamic> itemsJson = jsonDecode(record['food_items']);
      List<FoodItem> items = itemsJson.map((e) => FoodItem(
        id: e['id'] ?? DateTime.now().toString(),
        name: e['name'],
        quantity: (e['quantity'] as num).toDouble(),
        calories: e['calories'] as int,
        protein: (e['protein'] as num).toDouble(),
        carbs: (e['carbs'] as num).toDouble(),
        fats: (e['fats'] as num).toDouble(),
      )).toList();
      
      int index = updatedMeals.indexWhere((m) => m.title == type);
      if (index != -1) {
        updatedMeals[index] = updatedMeals[index].copyWith(foodItems: items, isCompleted: items.isNotEmpty);
      }
    }
    
    _dailyMeals = updatedMeals;
    _updateTotals();
    notifyListeners();
  }

  void addFoodToMeal(String mealTitle, FoodItem item) {
    int index = _dailyMeals.indexWhere((m) => m.title == mealTitle);
    if (index != -1) {
      List<FoodItem> newItems = List.from(_dailyMeals[index].foodItems)..add(item);
      _dailyMeals[index] = _dailyMeals[index].copyWith(foodItems: newItems, isCompleted: true);
      _saveMealToDb(mealTitle);
      _updateTotals();
      notifyListeners();
    }
  }

  Future<void> _saveMealToDb(String mealTitle) async {
    final meal = _dailyMeals.firstWhere((m) => m.title == mealTitle);
    final date = _formatDate(DateTime.now());
    await _dbService.saveMeal(
      date, 
      mealTitle, 
      meal.foodItems.map((e) => {
        'name': e.name,
        'quantity': e.quantity,
        'calories': e.calories,
        'protein': e.protein,
        'carbs': e.carbs,
        'fats': e.fats,
      }).toList(),
      {
        'calories': meal.calories,
        'protein': meal.protein,
        'carbs': meal.carbs,
        'fats': meal.fats,
      }
    );
  }

  Future<void> _saveConsumedToDb() async {
    final date = _formatDate(DateTime.now());
    await _dbService.saveDailyActivity(
      date: date,
      consumed: DataSanitizer.sanitizeCalories(_caloriesConsumed),
      burned: DataSanitizer.sanitizeCalories(caloriesBurned),
      steps: DataSanitizer.sanitizeSteps(_steps),
      distance: DataSanitizer.sanitizeDouble(distance),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) {
      await _handleDailyReset();
      refreshSteps();
      _syncService.syncOfflineData();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      await _saveConsumedToDb();
    }
  }

  void calculateTarget(OnboardingProvider onboarding) {
    double bmr = CalorieService.calculateBMR(
      weight: onboarding.weight,
      height: onboarding.height,
      age: onboarding.age,
      isMale: onboarding.gender.toLowerCase() == 'male',
    );
    
    double maintenance = CalorieService.calculateMaintenance(
      bmr: bmr,
      activityLevel: onboarding.activityLevel,
    );
    
    _targetCalories = CalorieService.calculateTargetCalories(
      maintenance: maintenance,
      currentWeight: onboarding.weight,
      targetWeight: onboarding.weight - 2, 
    );
  }

  String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return "Good Morning";
    if (hour >= 12 && hour < 17) return "Good Afternoon";
    if (hour >= 17 && hour < 21) return "Good Evening";
    return "Good Night";
  }

  String _formatDate(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> updateWidget() async {
    try {
      await HomeWidget.saveWidgetData<int>('current_steps', _steps);
      await HomeWidget.saveWidgetData<int>('daily_goal', _stepGoal);
      await HomeWidget.updateWidget(
        name: 'StepsWidgetProvider',
        androidName: 'StepsWidgetProvider',
      );
    } catch (e) {
      debugPrint("Error updating widget: $e");
    }
  }
}
