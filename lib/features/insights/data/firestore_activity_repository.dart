import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/activity_repository.dart';

class FirestoreActivityRepository implements ActivityRepository {
  final FirebaseFirestore db;
  FirestoreActivityRepository(this.db);
  @override
  Stream<List<GymActivity>> recent(String gym) => db
      .collection('tenants')
      .doc(gym)
      .collection('activityLog')
      .orderBy('at', descending: true)
      .limit(150)
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              GymActivity(
                  d['category'],
                  d['actor'],
                  d['action'],
                  d['record'],
                  List<String>.from(d['fields']),
                  (d['at'] as Timestamp).toDate())
          ]);
}
