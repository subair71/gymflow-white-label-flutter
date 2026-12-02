import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../domain/family_repository.dart';

class FirebaseFamilyRepository implements FamilyRepository {
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  FirebaseFamilyRepository(this.db, this.functions);
  @override
  Stream<FamilyPlan> watch(String gym, String payer) => db
      .collection('tenants')
      .doc(gym)
      .collection('families')
      .doc(payer)
      .snapshots()
      .map((d) => FamilyPlan(
          payer,
          List<String>.from(d.data()?['members'] ?? [payer]),
          DateTime.tryParse(d.data()?['renewal'] ?? '')));
  @override
  String requestId() => db.collection('tenants').doc().id;
  Future<void> _change(
      String gym, String payer, String action, Map<String, Object> args) async {
    await functions
        .httpsCallable('manageFamilyPlan')
        .call({'branch': gym, 'payer': payer, 'action': action, ...args});
  }

  @override
  Future<void> link(String gym, String payer, String member) =>
      _change(gym, payer, 'link', {'member': member, 'consent': true});
  @override
  Future<void> remove(String gym, String payer, String member) =>
      _change(gym, payer, 'remove', {'member': member});
  @override
  Future<void> renew(String gym, FamilyPlan plan, String id, int days,
          int minor, String method) =>
      _change(gym, plan.payer, 'renew', {
        'id': id,
        'days': days,
        'minor': minor,
        'method': method,
        'expectedMembers': plan.members
      });
}
