import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../domain/class_repository.dart';

class FirebaseClassRepository implements ClassRepository {
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  FirebaseClassRepository(this.db, this.functions, this.branch);
  final String? branch;
  CollectionReference<Map<String, dynamic>> _classes(String gym) =>
      db.collection('tenants').doc(gym).collection('classes');
  @override
  Stream<List<GymClass>> upcoming(String gym, DateTime from) => _classes(gym)
      .where('startsAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
      .orderBy('startsAt')
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map((doc) {
            final d = doc.data();
            return GymClass(
                doc.id,
                d['title'],
                d['coach'],
                d['studio'],
                (d['startsAt'] as Timestamp).toDate(),
                d['capacity'],
                d['booked']);
          }).toList());
  ClassSeat _seat(DocumentSnapshot<Map<String, dynamic>> d) =>
      ClassSeat(d.id, d.get('name'), d.get('status'));
  @override
  Stream<ClassSeat?> ownSeat(String gym, String id, String member) =>
      _classes(gym)
          .doc(id)
          .collection('roster')
          .doc(member)
          .snapshots()
          .map((d) => d.exists ? _seat(d) : null);
  @override
  Stream<List<ClassSeat>> roster(String gym, String id) => _classes(gym)
      .doc(id)
      .collection('roster')
      .orderBy('joinedAt')
      .snapshots()
      .map((s) => s.docs.map(_seat).toList());
  @override
  Future<void> create(String gym, String title, String coach, String studio,
      DateTime starts, int capacity) async {
    await _classes(gym).add({
      'title': title,
      'coach': coach,
      'studio': studio,
      'startsAt': Timestamp.fromDate(starts),
      'capacity': capacity,
      'booked': 0
    });
  }

  @override
  Future<void> change(String id, String action, {String? member}) async {
    await functions.httpsCallable('changeClassBooking').call({
      'branch': branch,
      'classId': id,
      'action': action,
      if (member != null) 'memberId': member
    });
  }
}
