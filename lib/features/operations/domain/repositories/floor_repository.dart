class FloorVisit {
  final String memberId, name;
  final DateTime checkedInAt;
  const FloorVisit(this.memberId, this.name, this.checkedInAt);
}

abstract interface class FloorRepository {
  Stream<List<FloorVisit>> inside(String gym);
  Future<void> leave(String gym, FloorVisit visit);
}
