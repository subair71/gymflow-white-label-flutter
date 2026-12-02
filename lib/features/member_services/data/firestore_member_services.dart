import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/member_services.dart';

class FirestoreMemberServices implements MemberServices {
  final FirebaseFirestore db;
  FirestoreMemberServices(this.db);
  DocumentReference<Map<String, dynamic>> _gym(String gym) =>
      db.collection('tenants').doc(gym);
  @override
  Stream<MessagePreferences> preferences(String gym, String member) => _gym(gym)
          .collection('members')
          .doc(member)
          .collection('preferences')
          .doc('messages')
          .snapshots()
          .map((s) {
        final d = s.data() ?? {};
        return MessagePreferences(
            bookings: d['bookings'] ?? true,
            training: d['training'] ?? true,
            marketing: d['marketing'] ?? false,
            quietStart: d['quietStart'] ?? 21,
            quietEnd: d['quietEnd'] ?? 7);
      });
  @override
  Future<void> savePreferences(
          String gym, String member, MessagePreferences v) =>
      _gym(gym)
          .collection('members')
          .doc(member)
          .collection('preferences')
          .doc('messages')
          .set({
        'bookings': v.bookings,
        'training': v.training,
        'marketing': v.marketing,
        'quietStart': v.quietStart,
        'quietEnd': v.quietEnd
      });
  @override
  Stream<List<GymAgreement>> agreements(String gym) => _gym(gym)
      .collection('agreements')
      .orderBy('published', descending: true)
      .snapshots()
      .map((s) => s.docs
          .map((d) => GymAgreement(
              d.id, d.get('title'), d.get('text'), d.get('version')))
          .toList());
  @override
  Stream<Set<String>> accepted(String gym, String member) => _gym(gym)
      .collection('members')
      .doc(member)
      .collection('signedAgreements')
      .snapshots()
      .map((s) => s.docs.map((d) => d.id).toSet());
  @override
  Future<void> publish(
      String gym, String title, String text, String version) async {
    await _gym(gym).collection('agreements').add({
      'title': title,
      'text': text,
      'version': version,
      'published': FieldValue.serverTimestamp()
    });
  }

  @override
  Future<void> sign(
      String gym, String member, GymAgreement a, String signature) async {
    final ref = _gym(gym)
        .collection('members')
        .doc(member)
        .collection('signedAgreements')
        .doc(a.id);
    await db.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) return;
      tx.set(ref, {
        'signature': signature,
        'version': a.version,
        'acceptedAt': FieldValue.serverTimestamp()
      });
    });
  }
}
