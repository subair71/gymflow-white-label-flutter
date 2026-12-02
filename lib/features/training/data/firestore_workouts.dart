import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/workout_repository.dart';

class FirestoreWorkouts implements WorkoutRepository {
  final FirebaseFirestore db;
  FirestoreWorkouts(this.db);
  DocumentReference<Map<String, dynamic>> _member(String gym, String member) =>
      db.collection('tenants').doc(gym).collection('members').doc(member);
  @override
  Stream<List<WorkoutSession>> history(String gym, String member) =>
      _member(gym, member)
          .collection('workouts')
          .orderBy('startedAt', descending: true)
          .limit(100)
          .snapshots()
          .map((s) => s.docs.map((d) {
                final v = d.data();
                return WorkoutSession(
                    d.id,
                    v['name'],
                    List<String>.from(v['exercises']),
                    (v['startedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
                    (v['finishedAt'] as Timestamp?)?.toDate());
              }).toList());
  @override
  Future<void> start(
      String gym, String member, String title, List<String> exercises) async {
    final m = _member(gym, member);
    final ref = m.collection('workouts').doc(),
        pointer = m.collection('workoutState').doc('current');
    await db.runTransaction((tx) async {
      final current = await tx.get(pointer);
      if (current.data()?['id'] != null) return;
      tx.set(ref, {
        'name': title,
        'exercises': exercises,
        'startedAt': FieldValue.serverTimestamp(),
        'finishedAt': null
      });
      tx.set(pointer, {'id': ref.id});
    });
  }

  @override
  Future<void> finish(String gym, String member, String id) async {
    final m = _member(gym, member),
        pointer = m.collection('workoutState').doc('current');
    await db.runTransaction((tx) async {
      if ((await tx.get(pointer)).data()?['id'] != id) return;
      tx.update(m.collection('workouts').doc(id),
          {'finishedAt': FieldValue.serverTimestamp()});
      tx.delete(pointer);
    });
  }

  @override
  Future<void> swap(String gym, String member, String id, int index,
      String original, String replacement) async {
    final session = _member(gym, member).collection('workouts').doc(id);
    await db.runTransaction((tx) async {
      final v = (await tx.get(session)).data()!;
      final a = List<String>.from(v['exercises']);
      if (v['finishedAt'] != null ||
          index >= a.length ||
          a[index] != original) {
        throw StateError('Session has changed.');
      }
      a[index] = replacement;
      tx.update(session, {'exercises': a});
    });
  }
}
