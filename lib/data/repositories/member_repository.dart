import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/cache/local_cache_service.dart';
import '../../core/firebase/firestore_paths.dart';
import '../models/member_model.dart';

final memberRepositoryProvider = Provider<MemberRepository>((ref) {
  return MemberRepository(
    firestore: FirebaseFirestore.instance,
    cache: LocalCacheService.instance,
  );
});

class MemberRepository {
  MemberRepository({
    required FirebaseFirestore firestore,
    required LocalCacheService cache,
  })  : _firestore = firestore,
        _cache = cache;

  final FirebaseFirestore _firestore;
  final LocalCacheService _cache;

  Stream<List<MemberModel>> watchMembers(String tenantId) {
    return _firestore
        .collection(FirestorePaths.members(tenantId))
        .orderBy('fullName')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => MemberModel.fromJson({...d.data(), 'id': d.id}))
          .toList();
      _cache.cacheMembers(
        tenantId,
        list.map((m) => m.toJson()).toList(),
      );
      return list;
    });
  }

  List<MemberModel> getCachedMembers(String tenantId) {
    return _cache.getCachedMembers(tenantId).map(MemberModel.fromJson).toList();
  }

  Future<void> upsertMember(MemberModel member) async {
    await _firestore
        .doc(FirestorePaths.member(member.tenantId, member.id))
        .set(member.toJson(), SetOptions(merge: true));
  }

  Future<MemberModel?> findByIdOrPhone(String gym, String input) async {
    final members = _firestore.collection(FirestorePaths.members(gym));
    if (!input.contains('/')) {
      final doc = await members.doc(input).get();
      if (doc.exists) {
        return MemberModel.fromJson({...doc.data()!, 'id': doc.id});
      }
    }
    final matches =
        await members.where('phone', isEqualTo: input).limit(2).get();
    if (matches.docs.length != 1) return null;
    final doc = matches.docs.single;
    return MemberModel.fromJson({...doc.data(), 'id': doc.id});
  }

  Future<MemberModel?> verifyQrOfflineFirst({
    required String tenantId,
    required String qrToken,
  }) async {
    final query = await _firestore
        .collection(FirestorePaths.members(tenantId))
        .where('qrToken', isEqualTo: qrToken)
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    final doc = query.docs.first;
    return MemberModel.fromJson({...doc.data(), 'id': doc.id});
  }
}
