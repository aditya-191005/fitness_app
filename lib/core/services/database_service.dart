import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'fitness_tracker.db');
    return await openDatabase(
      path,
      version: 10,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE weight_logs(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT UNIQUE,
            weight REAL
          )
        ''');
        await db.execute('''
          CREATE TABLE daily_steps (
            date TEXT PRIMARY KEY,
            steps INTEGER,
            calories_burned INTEGER,
            calories_consumed INTEGER DEFAULT 0,
            distance REAL DEFAULT 0.0,
            hourly_steps TEXT,
            hourly_calories TEXT,
            synced INTEGER DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE step_records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            steps INTEGER,
            timestamp TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE weight_records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            weight REAL,
            timestamp TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE heart_rate_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            bpm INTEGER,
            timestamp TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE food_catalog (
            id TEXT PRIMARY KEY,
            name TEXT UNIQUE,
            calories INTEGER,
            protein REAL,
            carbs REAL,
            fats REAL,
            unit TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE meal_logs (
            id TEXT PRIMARY KEY,
            date TEXT,
            meal_type TEXT,
            food_items TEXT,
            total_calories INTEGER,
            total_protein REAL,
            total_carbs REAL,
            total_fats REAL,
            timestamp TEXT
          )
        ''');
        
        await db.execute('''
          CREATE TABLE sensor_state (
            key TEXT PRIMARY KEY,
            value TEXT
          )
        ''');
        
        // Populate standard Indian foods as fallback
        await _seedFoodCatalog(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 10) {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS sensor_state (
                key TEXT PRIMARY KEY,
                value TEXT
              )
            ''');
          } catch (e) {}
        }
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS daily_steps (
              date TEXT PRIMARY KEY,
              steps INTEGER,
              calories_burned INTEGER,
              synced INTEGER DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS weight_logs(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date TEXT UNIQUE,
              weight REAL
            )
          ''');
        }
        if (oldVersion < 3) {
          try {
            await db.execute('ALTER TABLE daily_steps ADD COLUMN calories_consumed INTEGER DEFAULT 0');
          } catch (e) {}
        }
        if (oldVersion < 4) {
          try {
            await db.execute('ALTER TABLE daily_steps ADD COLUMN distance REAL DEFAULT 0.0');
          } catch (e) {}
        }
        if (oldVersion < 5) {
          try {
            await db.execute('ALTER TABLE daily_steps ADD COLUMN hourly_steps TEXT');
          } catch (e) {}
        }
        if (oldVersion < 6) {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS step_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                steps INTEGER,
                timestamp TEXT
              )
            ''');
          } catch (e) {}
        }
        if (oldVersion < 7) {
          try {
            await db.execute('ALTER TABLE daily_steps ADD COLUMN hourly_calories TEXT');
          } catch (e) {}
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS weight_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                weight REAL,
                timestamp TEXT
              )
            ''');
          } catch (e) {}
        }
        if (oldVersion < 8) {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS heart_rate_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                bpm INTEGER,
                timestamp TEXT
              )
            ''');
          } catch (e) {}
        }
        if (oldVersion < 9) {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS food_catalog (
                id TEXT PRIMARY KEY,
                name TEXT UNIQUE,
                calories INTEGER,
                protein REAL,
                carbs REAL,
                fats REAL,
                unit TEXT
              )
            ''');
            await db.execute('''
              CREATE TABLE IF NOT EXISTS meal_logs (
                id TEXT PRIMARY KEY,
                date TEXT,
                meal_type TEXT,
                food_items TEXT,
                total_calories INTEGER,
                total_protein REAL,
                total_carbs REAL,
                total_fats REAL,
                timestamp TEXT
              )
            ''');
            await _seedFoodCatalog(db);
          } catch (e) {}
        }
      },
    );
  }

  // Weight Log Methods
  Future<void> logWeight(DateTime date, double weight) async {
    final db = await database;
    String dateStr = _formatDate(date);
    await db.insert(
      'weight_logs',
      {'date': dateStr, 'weight': weight},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _seedFoodCatalog(Database db) async {
    final List<Map<String, dynamic>> initialFoods = [
      {'id': 'f1', 'name': 'Roti', 'calories': 85, 'protein': 3.0, 'carbs': 15.0, 'fats': 0.5, 'unit': '1 piece'},
      {'id': 'f2', 'name': 'Dal', 'calories': 150, 'protein': 8.0, 'carbs': 20.0, 'fats': 4.0, 'unit': '1 bowl'},
      {'id': 'f3', 'name': 'Rice', 'calories': 200, 'protein': 4.0, 'carbs': 45.0, 'fats': 0.4, 'unit': '1 plate'},
      {'id': 'f4', 'name': 'Paneer Sabzi', 'calories': 250, 'protein': 12.0, 'carbs': 8.0, 'fats': 18.0, 'unit': '1 portion'},
      {'id': 'f5', 'name': 'Milk', 'calories': 120, 'protein': 6.0, 'carbs': 10.0, 'fats': 7.0, 'unit': '1 glass'},
      {'id': 'f6', 'name': 'Egg (Boiled)', 'calories': 70, 'protein': 6.0, 'carbs': 0.6, 'fats': 5.0, 'unit': '1 pc'},
      {'id': 'f7', 'name': 'Chicken Curry', 'calories': 350, 'protein': 35.0, 'carbs': 5.0, 'fats': 20.0, 'unit': '1 bowl'},
      {'id': 'f8', 'name': 'Curd', 'calories': 60, 'protein': 3.5, 'carbs': 4.5, 'fats': 3.5, 'unit': '100g'},
    ];
    for (var food in initialFoods) {
      await db.insert('food_catalog', food, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  // Meal Log Methods
  Future<void> saveMeal(String date, String type, List<Map<String, dynamic>> items, Map<String, dynamic> totals) async {
    final db = await database;
    await db.insert('meal_logs', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'date': date,
      'meal_type': type,
      'food_items': jsonEncode(items),
      'total_calories': totals['calories'],
      'total_protein': totals['protein'],
      'total_carbs': totals['carbs'],
      'total_fats': totals['fats'],
      'timestamp': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getDailyMeals(String date) async {
    final db = await database;
    return await db.query('meal_logs', where: 'date = ?', whereArgs: [date]);
  }

  Future<List<Map<String, dynamic>>> searchLocalFood(String query) async {
    final db = await database;
    return await db.query('food_catalog', where: 'name LIKE ?', whereArgs: ['%$query%']);
  }


  Future<Map<String, double>> getMonthlyWeight(DateTime month) async {
    final db = await database;
    String yearMonth = "${month.year}-${month.month.toString().padLeft(2, '0')}";
    final List<Map<String, dynamic>> maps = await db.query(
      'weight_logs',
      where: "date LIKE ?",
      whereArgs: ["$yearMonth%"],
      orderBy: "date ASC",
    );

    return {
      for (var item in maps) item['date'] as String: (item['weight'] as num).toDouble()
    };
  }

  // Heart Rate Methods
  Future<void> saveHeartRate(int bpm) async {
    final db = await database;
    await db.insert('heart_rate_logs', {
      'bpm': bpm,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getHeartRateRecords(DateTime start, DateTime end) async {
    final db = await database;
    return await db.query(
      'heart_rate_logs',
      where: 'timestamp BETWEEN ? AND ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'timestamp DESC',
    );
  }

  Future<Map<String, int>> getMonthlyHeartRate(DateTime month) async {
    final db = await database;
    String yearMonth = "${month.year}-${month.month.toString().padLeft(2, '0')}";
    final List<Map<String, dynamic>> maps = await db.query(
      'heart_rate_logs',
      where: "timestamp LIKE ?",
      whereArgs: ["$yearMonth%"],
      orderBy: "timestamp ASC",
    );

    Map<String, List<int>> dailyValues = {};
    for (var item in maps) {
      String date = (item['timestamp'] as String).split('T')[0];
      dailyValues.putIfAbsent(date, () => []).add(item['bpm'] as int);
    }

    return dailyValues.map((date, values) => MapEntry(date, (values.reduce((a, b) => a + b) / values.length).round()));
  }

  // Step Counter Methods (Consolidated from LocalDB)
  Future<void> saveDailyActivity({
    required String date,
    int? steps,
    int? burned,
    int? consumed,
    double? distance,
    String? hourlySteps,
    String? hourlyCalories,
  }) async {
    final db = await database;
    Map<String, dynamic> data = {'date': date};
    if (steps != null) data['steps'] = steps;
    if (burned != null) data['calories_burned'] = burned;
    if (consumed != null) data['calories_consumed'] = consumed;
    if (distance != null) data['distance'] = distance;
    if (hourlySteps != null) data['hourly_steps'] = hourlySteps;
    if (hourlyCalories != null) data['hourly_calories'] = hourlyCalories;

    // Check if record exists to avoid overwriting with defaults if parameters are null
    final existing = await getSteps(date);
    if (existing != null) {
      // Use existing values if new ones are null
      data['steps'] ??= existing['steps'];
      data['calories_burned'] ??= existing['calories_burned'];
      data['calories_consumed'] ??= existing['calories_consumed'];
      data['distance'] ??= existing['distance'];
      data['hourly_steps'] ??= existing['hourly_steps'];
      data['hourly_calories'] ??= existing['hourly_calories'];
    }

    await db.insert(
      'daily_steps',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getSteps(String date) async {
    final db = await database;
    final results = await db.query(
      'daily_steps',
      where: 'date = ?',
      whereArgs: [date],
    );
    if (results.isNotEmpty) return results.first;
    return null;
  }

  Future<List<Map<String, dynamic>>> getUnsyncedSteps() async {
    final db = await database;
    return await db.query('daily_steps', where: 'synced = 0');
  }

  Future<void> markAsSynced(String date) async {
    final db = await database;
    await db.update(
      'daily_steps',
      {'synced': 1},
      where: 'date = ?',
      whereArgs: [date],
    );
  }

  Future<Map<String, Map<String, dynamic>>> getMonthlyActivity(DateTime month) async {
    final db = await database;
    String yearMonth = "${month.year}-${month.month.toString().padLeft(2, '0')}";
    final List<Map<String, dynamic>> maps = await db.query(
      'daily_steps',
      where: "date LIKE ?",
      whereArgs: ["$yearMonth%"],
      orderBy: "date ASC",
    );

    return {
      for (var item in maps) item['date'] as String: {
        'steps': (item['steps'] ?? 0) as int,
        'burned': (item['calories_burned'] ?? 0) as int,
        'consumed': (item['calories_consumed'] ?? 0) as int,
        'distance': (item['distance'] ?? 0.0) as double,
        'hourly_steps': item['hourly_steps'] as String?,
        'hourly_calories': item['hourly_calories'] as String?,
      }
    };
  }

  Future<List<Map<String, dynamic>>> getPast30DaysActivity() async {
    final db = await database;
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    final dateStr = _formatDate(thirtyDaysAgo);
    
    return await db.query(
      'daily_steps',
      where: 'date >= ?',
      whereArgs: [dateStr],
      orderBy: 'date DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getAllActivity() async {
    final db = await database;
    return await db.query('daily_steps', orderBy: 'date DESC');
  }

  // Step Record Methods for Hourly Tracking
  Future<void> saveStepRecord(int steps, DateTime timestamp) async {
    final db = await database;
    await db.insert('step_records', {
      'steps': steps,
      'timestamp': timestamp.toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getTodayStepRecords() async {
    final db = await database;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
    
    return await db.query(
      'step_records',
      where: 'timestamp >= ?',
      whereArgs: [startOfDay],
      orderBy: 'timestamp ASC',
    );
  }

  Future<void> clearTodayStepRecords() async {
    final db = await database;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
    await db.delete(
      'step_records',
      where: 'timestamp >= ?',
      whereArgs: [startOfDay],
    );
  }

  // Weight Record Methods
  Future<void> saveWeightRecord(double weight, DateTime timestamp) async {
    final db = await database;
    await db.insert('weight_records', {
      'weight': weight,
      'timestamp': timestamp.toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getWeightRecords(DateTime start, DateTime end) async {
    final db = await database;
    return await db.query(
      'weight_records',
      where: 'timestamp >= ? AND timestamp <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'timestamp ASC',
    );
  }

  Future<void> clearWeightRecordsForDay(DateTime day) async {
    final db = await database;
    final startOfDay = DateTime(day.year, day.month, day.day).toIso8601String();
    final endOfDay = DateTime(day.year, day.month, day.day, 23, 59, 59).toIso8601String();
    await db.delete(
      'weight_records',
      where: 'timestamp >= ? AND timestamp <= ?',
      whereArgs: [startOfDay, endOfDay],
    );
  }

  // Sensor State Methods
  Future<void> saveSensorState(String key, String value) async {
    final db = await database;
    await db.insert('sensor_state', {
      'key': key,
      'value': value
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getSensorState(String key) async {
    final db = await database;
    final results = await db.query('sensor_state', where: 'key = ?', whereArgs: [key]);
    if (results.isNotEmpty) return results.first['value'] as String?;
    return null;
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('weight_logs');
      await txn.delete('daily_steps');
      await txn.delete('step_records');
      await txn.delete('weight_records');
      await txn.delete('heart_rate_logs');
      await txn.delete('meal_logs');
      await txn.delete('sensor_state');
    });
    // Re-seed food catalog if it was cleared (though usually it's static)
    // await _seedFoodCatalog(db); 
  }

  String _formatDate(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }
}
