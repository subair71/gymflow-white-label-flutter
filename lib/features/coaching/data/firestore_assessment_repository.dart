import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/coaching_repository.dart';

class FirestoreAssessments implements AssessmentRepository {
  final FirebaseFirestore db;
  FirestoreAssessments(this.db);
  CollectionReference<Map<String, dynamic>> _items(String gym, String member) =>
      db
          .collection('tenants')
          .doc(gym)
          .collection('coaching')
          .doc(member)
          .collection('assessments');
  @override
  Stream<List<CoachAssessment>> watch(String gym, String member) =>
      _items(gym, member)
          .orderBy('recorded', descending: true)
          .limit(50)
          .snapshots()
          .map((s) => [
                for (final d in s.docs)
                  CoachAssessment(
                      d['movement'],
                      d['observation'],
                      (d.data()['recorded'] as Timestamp?)?.toDate() ??
                          DateTime.now(),
                      (d['review'] as Timestamp).toDate())
              ]);
  @override
  Future<void> record(String gym, String member, String coach, String movement,
      String observation, DateTime review) async {
    await _items(gym, member).add({
      'coach': coach,
      'movement': movement,
      'observation': observation,
      'review': Timestamp.fromDate(review),
      'recorded': FieldValue.serverTimestamp()
    });
  }
}
