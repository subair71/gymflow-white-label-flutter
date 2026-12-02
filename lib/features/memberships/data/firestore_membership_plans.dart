import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/workspace_session.dart';
import '../domain/membership_plan.dart';

class FirestoreMembershipPlans implements MembershipPlans {
  final FirebaseFirestore db;
  FirestoreMembershipPlans(this.db);
  @override
  Stream<List<MembershipPlan>> watch(String gym) => db
      .collection('tenants')
      .doc(gym)
      .collection('plans')
      .snapshots()
      .map((s) => [
            MembershipPlan.standard,
            for (final d in s.docs)
              if (d.id != MembershipPlan.standard.id &&
                  d.data()['name'] is String &&
                  d.data()['durationDays'] is int &&
                  d.data()['price'] is num)
                MembershipPlan(d.id, d.get('name'), d.get('durationDays'),
                    (d.get('price') as num).toDouble())
          ]);
  @override
  Future<void> create(String gym, String name, int days, double price) async {
    await db
        .collection('tenants')
        .doc(gym)
        .collection('plans')
        .add({'name': name, 'durationDays': days, 'price': price});
  }
}

final membershipPlansProvider = Provider<MembershipPlans>(
    (ref) => FirestoreMembershipPlans(FirebaseFirestore.instance));
final availablePlansProvider =
    StreamProvider.autoDispose<List<MembershipPlan>>((ref) {
  final gym = ref.watch(workspaceSessionProvider).tenantId;
  return gym == null
      ? Stream.value([MembershipPlan.standard])
      : ref.watch(membershipPlansProvider).watch(gym);
});
