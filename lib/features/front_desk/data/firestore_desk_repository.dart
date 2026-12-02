import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/desk_repository.dart';

class FirestoreDeskRepository implements DeskRepository {
  final FirebaseFirestore db;
  FirestoreDeskRepository(this.db);
  DocumentReference<Map<String, dynamic>> _gym(String id) =>
      db.collection('tenants').doc(id);
  DateTime? _date(Object? v) => v is Timestamp
      ? v.toDate()
      : v is String
          ? DateTime.tryParse(v)
          : null;
  @override
  Stream<List<TrialLead>> leads(String gym) =>
      _gym(gym).collection('enquiries').snapshots().map((s) {
        final rows = [
          for (final d in s.docs)
            TrialLead(
                d.id,
                d.data()['name'] ?? 'Member enquiry',
                d.data()['interest'] ?? '',
                d.data()['stage'] ?? 'newLead',
                d.data()['owner'] ?? '',
                _date(d.data()['followUp']))
        ];
        return rows
          ..sort((a, b) => (a.followUp?.millisecondsSinceEpoch ?? 0)
              .compareTo(b.followUp?.millisecondsSinceEpoch ?? 0));
      });
  @override
  Future<void> record(String gym, String name, String interest, String owner,
      DateTime next) async {
    await _gym(gym).collection('enquiries').add({
      'name': name,
      'interest': interest,
      'owner': owner,
      'stage': 'newLead',
      'followUp': Timestamp.fromDate(next)
    });
  }

  @override
  Future<void> progress(String gym, TrialLead current, String stage,
      String owner, DateTime next) async {
    final doc = _gym(gym).collection('enquiries').doc(current.id);
    await db.runTransaction((tx) async {
      final old = await tx.get(doc);
      if (!old.exists || (old.data()?['stage'] ?? 'newLead') != current.stage) {
        throw StateError('Enquiry changed.');
      }
      tx.update(doc, {
        'stage': stage,
        'owner': owner,
        'followUp': Timestamp.fromDate(next)
      });
    });
  }

  @override
  Stream<List<GuestPass>> passes(String gym, String member) => _gym(gym)
          .collection('guestPasses')
          .where('member', isEqualTo: member)
          .snapshots()
          .map((s) {
        final rows = [
          for (final d in s.docs)
            GuestPass(
                d.id, d['name'], (d['expiry'] as Timestamp).toDate(), d['used'])
        ];
        return rows..sort((a, b) => b.expiry.compareTo(a.expiry));
      });
  @override
  Future<void> invite(String gym, String member, String name) async {
    await _gym(gym).collection('guestPasses').add({
      'member': member,
      'name': name,
      'used': false,
      'issued': FieldValue.serverTimestamp(),
      'expiry': Timestamp.fromDate(
          DateTime.now().toUtc().add(const Duration(days: 7)))
    });
  }

  @override
  Future<void> redeem(
      String gym, String code, String staff, bool createLead) async {
    final base = _gym(gym), pass = base.collection('guestPasses').doc(code);
    await db.runTransaction((tx) async {
      final row = await tx.get(pass);
      if (!row.exists ||
          row['used'] == true ||
          !(row['expiry'] as Timestamp).toDate().isAfter(DateTime.now())) {
        throw StateError('Pass expired or already used.');
      }
      tx.update(pass, {
        'used': true,
        'redeemedBy': staff,
        'redeemedAt': FieldValue.serverTimestamp()
      });
      if (createLead) {
        tx.set(base.collection('enquiries').doc('guest_$code'), {
          'name': row['name'],
          'source': 'Guest visit',
          'interest': 'Trial follow-up',
          'owner': staff,
          'stage': 'trial',
          'followUp': FieldValue.serverTimestamp()
        });
      }
    });
  }
}
