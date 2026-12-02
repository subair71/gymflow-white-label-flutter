import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/repositories/floor_repository.dart';

class FirestoreFloorRepository implements FloorRepository {
  final FirebaseFirestore db;
  FirestoreFloorRepository(this.db);
  CollectionReference<Map<String, dynamic>> _floor(String gym) =>
      db.collection('tenants').doc(gym).collection('onFloor');
  @override
  Stream<List<FloorVisit>> inside(String gym) =>
      _floor(gym).where('inside', isEqualTo: true).snapshots().map((s) {
        final rows = s.docs
            .map((d) => FloorVisit(d.id, d.get('name'),
                (d.get('changedAt') as Timestamp).toDate()))
            .toList();
        return rows..sort((a, b) => a.checkedInAt.compareTo(b.checkedInAt));
      });
  @override
  Future<void> leave(String gym, FloorVisit visit) async {
    final doc = _floor(gym).doc(visit.memberId);
    await db.runTransaction((tx) async {
      final rec = await tx.get(doc);
      if (!rec.exists || rec.get('inside') != true) return;
      if ((rec.get('changedAt') as Timestamp).toDate() != visit.checkedInAt) {
        throw StateError('Visit changed. Refresh and retry.');
      }
      tx.update(
          doc, {'inside': false, 'changedAt': FieldValue.serverTimestamp()});
    });
  }
}
