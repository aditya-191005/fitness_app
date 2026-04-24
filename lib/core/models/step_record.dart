class StepRecord {
  final int steps;
  final DateTime timestamp;

  StepRecord({required this.steps, required this.timestamp});

  Map<String, dynamic> toMap() {
    return {
      'steps': steps,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory StepRecord.fromMap(Map<String, dynamic> map) {
    return StepRecord(
      steps: map['steps'] as int,
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }
}
