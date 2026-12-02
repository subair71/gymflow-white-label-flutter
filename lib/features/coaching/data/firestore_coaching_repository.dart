import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/coaching_repository.dart';

class FirestoreCoachingRepository implements CoachingRepository {
  final FirebaseFirestore db;
  FirestoreCoachingRepository(this.db);
  CollectionReference<Map<String, dynamic>> _plans(String gym) =>
      db.collection('tenants').doc(gym).collection('coaching');
  ClientPlan _plan(DocumentSnapshot<Map<String, dynamic>> d) {
    final v = d.data()!;
    return ClientPlan(
        d.id, v['coachUid'], v['name'], List<String>.from(v['exercises']));
  }

  @override
  Stream<List<ClientPlan>> watchClients(String gym, String coach) => _plans(gym)
      .where('coachUid', isEqualTo: coach)
      .snapshots()
      .map((s) => s.docs.map(_plan).toList());
  @override
  Stream<ClientPlan?> watchPlan(String gym, String member) => _plans(gym)
      .doc(member)
      .snapshots()
      .map((s) => s.exists ? _plan(s) : null);
  @override
  Future<void> assign(String gym, String member, String coach) async {
    final ref = _plans(gym).doc(member);
    await db.runTransaction((tx) async {
      final old = await tx.get(ref);
      if (old.exists) {
        tx.update(ref, {'coachUid': coach});
      } else {
        tx.set(ref, {'coachUid': coach, 'name': '', 'exercises': <String>[]});
      }
    });
  }

  @override
  Future<void> publish(
          String gym, String member, String title, List<String> exercises) =>
      _plans(gym).doc(member).update({'name': title, 'exercises': exercises});
  @override
  Stream<List<CoachingMessage>> messages(String gym, String member) =>
      _plans(gym)
          .doc(member)
          .collection('messages')
          .orderBy('at', descending: true)
          .limit(50)
          .snapshots()
          .map((s) => s.docs
              .map((d) => CoachingMessage(d.get('sender'), d.get('text')))
              .toList());
  @override
  Future<void> send(
      String gym, String member, String sender, String text) async {
    await _plans(gym).doc(member).collection('messages').add(
        {'text': text, 'sender': sender, 'at': FieldValue.serverTimestamp()});
  }
}
