class GymClass {
  final String id, title, coach, studio;
  final DateTime startsAt;
  final int capacity, booked;
  const GymClass(this.id, this.title, this.coach, this.studio, this.startsAt,
      this.capacity, this.booked);
}

class ClassSeat {
  final String id, name, status;
  const ClassSeat(this.id, this.name, this.status);
}

abstract interface class ClassRepository {
  Stream<List<GymClass>> upcoming(String gym, DateTime from);
  Stream<ClassSeat?> ownSeat(String gym, String id, String member);
  Stream<List<ClassSeat>> roster(String gym, String id);
  Future<void> create(String gym, String title, String coach, String studio,
      DateTime starts, int capacity);
  Future<void> change(String id, String action, {String? member});
}
