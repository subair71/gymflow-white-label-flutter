class GymActivity {
  final String category, actor, action, record;
  final List<String> fields;
  final DateTime at;
  const GymActivity(this.category, this.actor, this.action, this.record,
      this.fields, this.at);
}

abstract interface class ActivityRepository {
  Stream<List<GymActivity>> recent(String gym);
}
