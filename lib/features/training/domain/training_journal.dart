class TrainingEntry {
  final String id, type, name, unit;
  final double amount;
  final int reps;
  final bool shared;
  final String? workoutId;
  final DateTime recordedAt;
  const TrainingEntry(
      {this.workoutId,
      this.shared = false,
      required this.id,
      required this.type,
      required this.name,
      required this.amount,
      required this.unit,
      required this.reps,
      required this.recordedAt});
}

abstract interface class TrainingJournal {
  Stream<List<TrainingEntry>> watch(String gym, String member);
  Future<void> save(String gym, String member, TrainingEntry entry);
  Stream<List<TrainingEntry>> sharedWithCoach(String gym, String member);
  Future<void> share(String gym, String member, String id, bool enabled);
  String nextId();
}
