class MembershipPause {
  final DateTime start, end;
  final bool extendExpiry;
  const MembershipPause(this.start, this.end, this.extendExpiry);
}

abstract interface class PauseRepository {
  Stream<List<MembershipPause>> history(String gym, String member);
  String nextId();
  Future<void> schedule(String member, String id, DateTime start, DateTime end,
      bool extendExpiry);
}
