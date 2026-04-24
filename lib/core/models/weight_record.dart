class WeightRecord {
  final double weight;
  final DateTime timestamp;

  WeightRecord({required this.weight, required this.timestamp});

  Map<String, dynamic> toMap() {
    return {
      'weight': weight,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory WeightRecord.fromMap(Map<String, dynamic> map) {
    return WeightRecord(
      weight: (map['weight'] as num).toDouble(),
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }
}
