import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../domain/membership_pause.dart';

class FirebasePauseRepository implements PauseRepository {
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  FirebasePauseRepository(this.db, this.functions,this.branch);
  final String? branch;
  @override
  String nextId() => db.collection('tenants').doc().id;
  @override
  Stream<List<MembershipPause>> history(String gym, String member) => db
      .collection('tenants')
      .doc(gym)
      .collection('members')
      .doc(member)
      .collection('pauseHistory')
      .orderBy('at', descending: true)
      .limit(30)
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              MembershipPause(DateTime.parse(d['pauseStart']).toLocal(),
                  DateTime.parse(d['pauseEnd']).toLocal(), d['extendExpiry'])
          ]);
  @override
  Future<void> schedule(String member, String id, DateTime start, DateTime end,
      bool extendExpiry) async {
    await functions.httpsCallable('scheduleMembershipPause').call({
      'branch':branch,
      'member': member,
      'id': id,
      'start': start.millisecondsSinceEpoch,
      'end': end.millisecondsSinceEpoch,
      'extendExpiry': extendExpiry
    });
  }
}
