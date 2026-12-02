class WorkoutSession {
  final String id, name;
  final List<String> exercises;
  final DateTime startedAt;
  final DateTime? finishedAt;
  const WorkoutSession(
      this.id, this.name, this.exercises, this.startedAt, this.finishedAt);
}

abstract interface class WorkoutRepository {
  Stream<List<WorkoutSession>> history(String gym, String member);
  Future<void> start(
      String gym, String member, String title, List<String> exercises);
  Future<void> finish(String gym, String member, String id);
  Future<void> swap(String gym, String member, String id, int index,
      String original, String replacement);
}
