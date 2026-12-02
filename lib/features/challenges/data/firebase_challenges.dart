import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../domain/challenge_repository.dart';

class FirebaseChallenges implements ChallengeRepository {
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  FirebaseChallenges(this.db, this.functions);
  @override
  Stream<List<ChallengeScore>> scores(String gym, String week) => db
      .collection('tenants')
      .doc(gym)
      .collection('challengeWeeks')
      .doc(week)
      .collection('scores')
      .orderBy('count', descending: true)
      .limit(50)
      .snapshots()
      .map((s) =>
          [for (final d in s.docs) ChallengeScore(d['alias'], d['count'])]);
  @override
  Stream<ChallengeScore?> own(String gym, String member, String week) => db
      .collection('tenants')
      .doc(gym)
      .collection('members')
      .doc(member)
      .collection('challengeEntries')
      .doc(week)
      .snapshots()
      .map((d) => d.exists
          ? ChallengeScore(d['alias'], (d['days'] as List).length)
          : null);
  @override
  Future<void> join(String alias) async {
    await functions
        .httpsCallable('joinGymChallenge')
        .call({'action': 'join', 'alias': alias});
  }

  @override
  Future<void> leave() async {
    await functions.httpsCallable('joinGymChallenge').call({'action': 'leave'});
  }
}
