import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/cache/local_cache_service.dart';
import '../../core/firebase/firestore_paths.dart';

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository(
    firestore: FirebaseFirestore.instance,
    cache: LocalCacheService.instance,
    connectivity: Connectivity(),
  );
});

class AttendanceRepository {
  AttendanceRepository({
    required FirebaseFirestore firestore,
    required LocalCacheService cache,
    required Connectivity connectivity,
  })  : _firestore = firestore,
        _cache = cache,
        _connectivity = connectivity;

  final FirebaseFirestore _firestore;
  final LocalCacheService _cache;
  final Connectivity _connectivity;

  Future<void> recordCheckIn({
    required String tenantId,
    required String memberId,
    required String memberName,
    required String method, // qr | manual
  }) async {
    final recordId = '${memberId}_${DateTime.now().millisecondsSinceEpoch}';
    final payload = {
      'id': recordId,
      'tenantId': tenantId,
      'memberId': memberId,
      'memberName': memberName,
      'method': method,
      'checkedInAt': DateTime.now().toUtc().toIso8601String(),
    };

    final results = await _connectivity.checkConnectivity();
    final online = results.any((r) => r != ConnectivityResult.none);
    if (!online) {
      await _cache.enqueueOfflineMutation({
        'id': recordId,
        'type': 'attendance_checkin',
        'uid': FirebaseAuth.instance.currentUser!.uid,
        'tenantId': tenantId,
        'payload': payload,
      });
      return;
    }

    await _firestore
        .collection(FirestorePaths.attendance(tenantId))
        .doc(recordId)
        .set(payload);
  }
}
