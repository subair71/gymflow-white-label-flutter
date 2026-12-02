class PtSlot {
  final String id, coachId, coach, status;
  final DateTime start;
  const PtSlot(this.id, this.coachId, this.coach, this.status, this.start);
}

class PtPackage {
  final int available, reserved, completed;
  final DateTime until;
  const PtPackage(this.available, this.reserved, this.completed, this.until);
}

abstract interface class PtRepository {
  Stream<List<PtSlot>> timetable(String gym, DateTime from);
  Stream<PtPackage?> balance(String gym, String member);
  Stream<Set<String>> booked(String gym, String member);
  Stream<String?> attendee(String gym, String slot);
  Future<void> publish(DateTime start);
  Future<void> issue(
      String member, int credits, DateTime until, String requestId);
  Future<void> reserve(String slot);
  Future<void> cancel(String slot);
  Future<void> complete(String slot);
}
