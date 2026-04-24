import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../features/onboarding/presentation/bloc/onboarding_provider.dart';
import '../providers/fitness_provider.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection References
  CollectionReference get _usersCollection => _firestore.collection('users');

  // Sync User Data (Profile & Onboarding)
  Future<void> syncUserData(OnboardingProvider provider) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _usersCollection.doc(user.uid).set({
      'name': provider.userName,
      'gender': provider.gender,
      'age': provider.age,
      'height': provider.height,
      'weight': provider.weight,
      'activityLevel': provider.activityLevel,
      'goal': provider.goal,
      'lastSync': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> syncDailyStats(FitnessProvider fitness) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final dateKey = DateTime.now().toIso8601String().split('T')[0];

    await _usersCollection.doc(user.uid).collection('daily_stats').doc(dateKey).set({
      'steps': fitness.steps,
      'caloriesConsumed': fitness.caloriesConsumed,
      'caloriesBurned': fitness.caloriesBurned,
      'distance': fitness.distance,
      'hourlySteps': fitness.hourlySteps,
      'targetCalories': fitness.targetCalories,
      'timestamp': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> syncSpecificDayStats({
    required String dateKey,
    required int steps,
    required int burned,
    required int consumed,
    required double distance,
    String? hourlySteps,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _usersCollection.doc(user.uid).collection('daily_stats').doc(dateKey).set({
      'steps': steps,
      'caloriesBurned': burned,
      'caloriesConsumed': consumed,
      'distance': distance,
      'hourlySteps': hourlySteps,
      'timestamp': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Auth Methods
  Future<UserCredential?> signInAnonymously() async {
    try {
      return await _auth.signInAnonymously();
    } catch (e) {
      print("Firebase Auth Error: $e");
      return null;
    }
  }

  Stream<User?> get authStateChanges => _auth.authStateChanges();
}
