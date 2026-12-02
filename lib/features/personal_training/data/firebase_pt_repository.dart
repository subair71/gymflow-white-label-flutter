import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../domain/pt_repository.dart';

class FirebasePtRepository implements PtRepository {
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  FirebasePtRepository(this.db, this.functions, this.branch);
  final String? branch;
  DocumentReference<Map<String, dynamic>> _gym(String id) =>
      db.collection('tenants').doc(id);
  @override
  Stream<List<PtSlot>> timetable(String gym, DateTime from) => _gym(gym)
      .collection('ptSlots')
      .where('start', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
      .orderBy('start')
      .limit(200)
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              PtSlot(d.id, d['coachUid'], d['coachName'], d['status'],
                  (d['start'] as Timestamp).toDate())
          ]);
  @override
  Stream<PtPackage?> balance(String gym, String member) => _gym(gym)
      .collection('ptPackages')
      .doc(member)
      .snapshots()
      .map((d) => d.exists
          ? PtPackage(d['available'], d['reserved'], d['completed'],
              (d['until'] as Timestamp).toDate())
          : null);
  @override
  Stream<Set<String>> booked(String gym, String member) => _gym(gym)
      .collection('ptPackages')
      .doc(member)
      .collection('appointments')
      .where('status', isEqualTo: 'reserved')
      .snapshots()
      .map((s) => s.docs.map((d) => d['slot'] as String).toSet());
  @override
  Stream<String?> attendee(String gym, String slot) => _gym(gym)
      .collection('ptSlots')
      .doc(slot)
      .collection('private')
      .doc('booking')
      .snapshots()
      .map((d) => d.data()?['name'] as String?);
  Future<void> _call(String action, Map<String, Object> fields) async {
    await functions
        .httpsCallable('managePersonalTraining')
        .call({'branch': branch, 'action': action, ...fields});
  }

  @override
  Future<void> publish(DateTime start) =>
      _call('open', {'start': start.millisecondsSinceEpoch});
  @override
  Future<void> issue(
          String member, int credits, DateTime until, String requestId) =>
      _call('issue', {
        'member': member,
        'credits': credits,
        'until': until.millisecondsSinceEpoch,
        'requestId': requestId
      });
  @override
  Future<void> reserve(String slot) => _call('reserve', {'slot': slot});
  @override
  Future<void> cancel(String slot) => _call('cancel', {'slot': slot});
  @override
  Future<void> complete(String slot) => _call('complete', {'slot': slot});
}
