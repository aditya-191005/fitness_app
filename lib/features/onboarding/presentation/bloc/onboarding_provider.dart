import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/services/database_service.dart';

class OnboardingProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  final DatabaseService _dbService = DatabaseService();
  String get goal => "Maintenance"; // Default goal as getter for Firebase compatibility
  bool _isOnboardingCompleted = false;
  bool get isOnboardingCompleted => _isOnboardingCompleted;
  
  bool _isPremium = false;
  bool get isPremium => _isPremium;
  
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_mode', mode.index);
    notifyListeners();
  }

  String? _profileImagePath;
  String? get profileImagePath => _profileImagePath;

  final Completer<void> _initCompleter = Completer<void>();
  Future<void> get initialized => _initCompleter.future;

  OnboardingProvider() {
    _init();
  }

  Future<void> _init() async {
    try {
      // Add a safety timeout to preference and database loading
      await _loadFromPrefs().timeout(
        const Duration(seconds: 5),
        onTimeout: () => debugPrint('Onboarding initialization timed out'),
      );
    } catch (e) {
      debugPrint('Error during onboarding initialization: $e');
    } finally {
      if (!_initCompleter.isCompleted) {
        _initCompleter.complete();
      }
    }
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _isOnboardingCompleted = prefs.getBool('onboarding_completed') ?? false;
    _userName = prefs.getString('user_name') ?? '';
    _age = prefs.getInt('age') ?? 25;
    _gender = prefs.getString('gender') ?? '';
    _height = prefs.getDouble('height') ?? 175;
    _weight = prefs.getDouble('weight') ?? 70;
    _diet = prefs.getString('diet') ?? '';
    _activityLevel = prefs.getString('activity_level') ?? '';
    _targetWeight = prefs.getDouble('target_weight') ?? 65.0;
    _isMetricHeight = prefs.getBool('is_metric_height') ?? false;
    _isMetricWeight = prefs.getBool('is_metric_weight') ?? true;
    _isPremium = prefs.getBool('is_premium') ?? false;
    _profileImagePath = prefs.getString('profile_image_path');

    int themeIndex = prefs.getInt('theme_mode') ?? ThemeMode.system.index;
    _themeMode = ThemeMode.values[themeIndex];

    // Load weight history in the background to avoid blocking splash
    _loadWeightHistory();
    notifyListeners();
  }

  Future<void> finalizeOnboarding() async {
    _isOnboardingCompleted = true;
    await saveProfile();
  }

  Future<void> saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', _isOnboardingCompleted);
    await prefs.setString('user_name', _userName);
    await prefs.setInt('age', _age);
    await prefs.setString('gender', _gender);
    await prefs.setDouble('height', _height);
    await prefs.setDouble('weight', _weight);
    await prefs.setString('diet', _diet);
    await prefs.setString('activity_level', _activityLevel);
    await prefs.setBool('is_metric_height', _isMetricHeight);
    await prefs.setBool('is_metric_weight', _isMetricWeight);
    if (_profileImagePath != null) {
      await prefs.setString('profile_image_path', _profileImagePath!);
    }
    
    await syncToFirebase();
    notifyListeners();
  }

  int _currentStep = 0;
  String _userName = '';
  int _age = 25;
  String _gender = '';
  double _height = 175; // storage in cm
  double _weight = 70; // storage in kg
  double _targetWeight = 65.0;
  String _diet = '';
  String _activityLevel = '';
  
  bool _isMetricHeight = false; // By default FT/IN as requested
  bool _isMetricWeight = true; // By default KG as requested

  int get currentStep => _currentStep;
  String get userName => _userName;
  int get age => _age;
  String get gender => _gender;
  double get height => _height;
  double get weight => _weight;
  String get diet => _diet;
  String get activityLevel => _activityLevel;
  double get targetWeight => _targetWeight;
  bool get getIsOnboardingCompleted => _isOnboardingCompleted;
  
  Map<String, double> _weightLogs = {};
  Map<String, double> get weightLogs => _weightLogs;

  Future<void> addWeightLog(double weight, [DateTime? date]) async {
    final logDate = date ?? DateTime.now();
    // Correct Precision: Round to 1 decimal
    double normalizedWeight = double.parse(weight.toStringAsFixed(1));
    // Only update profile current weight if it's today's log or after
    final now = DateTime.now();
    final isLatest = logDate.year > now.year || (logDate.year == now.year && logDate.month > now.month) || (logDate.year == now.year && logDate.month == now.month && logDate.day >= now.day);
    if (isLatest) {
      _weight = normalizedWeight;
    }
    
    // Save to daily log (existing one-record-per-day)
    await _dbService.logWeight(logDate, normalizedWeight);
    
    // Save to granular records (multiple per day possible)
    await _dbService.saveWeightRecord(normalizedWeight, logDate);

    await loadMonthlyWeight(logDate);
    _saveWeightHistory();
    notifyListeners();
  }

  Future<void> loadMonthlyWeight(DateTime month) async {
    _weightLogs = await _dbService.getMonthlyWeight(month);
    notifyListeners();
  }

  Future<void> _saveWeightHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('weight', _weight);
    await prefs.setDouble('target_weight', _targetWeight);
  }

  Future<void> _loadWeightHistory() async {
    await loadMonthlyWeight(DateTime.now());
  }
  bool get isMetricHeight => _isMetricHeight;
  bool get isMetricWeight => _isMetricWeight;
  void setStep(int step) {
    _currentStep = step;
    notifyListeners();
  }

  void setUnitHeight(bool isMetric) {
    _isMetricHeight = isMetric;
    notifyListeners();
  }

  void setUnitWeight(bool isMetric) {
    _isMetricWeight = isMetric;
    notifyListeners();
  }

  void setUserName(String name) {
    _userName = name;
    notifyListeners();
  }

  void setAge(int age) {
    _age = age;
    notifyListeners();
  }

  void setGender(String gender) {
    _gender = gender;
    notifyListeners();
  }

  void setHeight(double height) {
    _height = height;
    notifyListeners();
  }

  void setWeight(double weight) {
    _weight = double.parse(weight.toStringAsFixed(1));
    notifyListeners();
  }

  void setDiet(String diet) {
    _diet = diet;
    notifyListeners();
  }

  void setProfileImage(String? path) {
    _profileImagePath = path;
    saveProfile();
  }

  void setTargetWeight(double weight) {
    _targetWeight = double.parse(weight.toStringAsFixed(1));
    _saveWeightHistory();
    notifyListeners();
  }

  void setActivityLevel(String level) {
    _activityLevel = level;
    notifyListeners();
  }

  void togglePremium(bool value) async {
    _isPremium = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_premium', value);
    notifyListeners();
  }

  double get profileCompletionPercentage {
    int totalFields = 6;
    int completedFields = 0;
    
    if (_userName.isNotEmpty && _userName != "Athlete") completedFields++;
    if (_age > 0) completedFields++;
    if (_height > 0) completedFields++;
    if (_weight > 0) completedFields++;
    if (_activityLevel.isNotEmpty) completedFields++;
    if (_diet.isNotEmpty) completedFields++;
    
    return (completedFields / totalFields).clamp(0.0, 1.0);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _isOnboardingCompleted = false;
    _userName = '';
    _age = 25;
    _gender = '';
    _height = 175;
    _weight = 70;
    _targetWeight = 65.0;
    _diet = '';
    _activityLevel = '';
    _profileImagePath = null;
    notifyListeners();
  }

  Future<void> syncToFirebase() async {
    await _firebaseService.syncUserData(this);
  }
}
