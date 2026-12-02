import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/training_journal.dart';

class FirestoreTrainingJournal implements TrainingJournal {
  final FirebaseFirestore db;
  FirestoreTrainingJournal(this.db);
  CollectionReference<Map<String, dynamic>> _entries(
          String gym, String member) =>
      db
          .collection('tenants')
          .doc(gym)
          .collection('members')
          .doc(member)
          .collection('trainingJournal');
  @override
  String nextId() => db.collection('tenants').doc().id;
  @override
  Stream<List<TrainingEntry>> watch(String gym, String member) =>
      _entries(gym, member)
          .orderBy('recordedAt', descending: true)
          .limit(150)
          .snapshots()
          .map((s) => s.docs.map((doc) {
                final d = doc.data();
                return TrainingEntry(
                    id: doc.id,
                    workoutId: d['workoutId'] as String?,
                    type: d['type'],
                    name: d['name'],
                    amount: (d['amount'] as num).toDouble(),
                    unit: d['unit'],
                    reps: d['reps'],
                    recordedAt: (d['recordedAt'] as Timestamp).toDate());
              }).toList());
  @override
  Future<void> save(String gym, String member, TrainingEntry entry) =>
      _entries(gym, member).doc(entry.id).set({
        if (entry.workoutId != null) 'workoutId': entry.workoutId,
        'type': entry.type,
        'name': entry.name,
        'amount': entry.amount,
        'unit': entry.unit,
        'reps': entry.reps,
        'recordedAt': Timestamp.fromDate(entry.recordedAt),
      });
}
