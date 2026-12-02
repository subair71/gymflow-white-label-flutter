import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase/firestore_paths.dart';
import 'local_cache_service.dart';
import '../../data/repositories/payment_repository.dart';

final syncQueueServiceProvider = Provider<SyncQueueService>((ref) {
  final service = SyncQueueService(
    firestore: FirebaseFirestore.instance,
    cache: LocalCacheService.instance,
    connectivity: Connectivity(),
  );
  ref.onDispose(service.dispose);
  return service;
});

class SyncQueueService {
  SyncQueueService({
    required FirebaseFirestore firestore,
    required LocalCacheService cache,
    required Connectivity connectivity,
  })  : _firestore = firestore,
        _cache = cache,
        _connectivity = connectivity;

  final FirebaseFirestore _firestore;
  final LocalCacheService _cache;
  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _isSyncing = false;

  void startListening() {
    if (_sub != null) {
      _tryFlush();
      return;
    }
    _tryFlush();
    _sub = _connectivity.onConnectivityChanged.listen((results) {
      final hasNetwork = results.any((r) => r != ConnectivityResult.none);
      if (hasNetwork) {
        _tryFlush();
      }
    });
  }

  Future<void> _tryFlush() async {
    try {
      await flushQueue();
    } on FirebaseException {/* Keep pending writes for the next connection. */}
  }

  Future<void> flushQueue() async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final pending = _cache.getPendingMutations();
      for (final op in pending) {
        final id = op['id'] as String;
        final type = op['type'] as String;
        final tenantId = op['tenantId'] as String;
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null ||
            _cache.activeTenantId != tenantId ||
            (op['uid'] != null && op['uid'] != uid)) {
          continue;
        }
        final payload = Map<String, dynamic>.from(op['payload'] as Map);

        if (type == 'attendance_checkin') {
          await _firestore
              .collection(FirestorePaths.attendance(tenantId))
              .doc(id)
              .set(payload, SetOptions(merge: true));
        } else if (type == 'membership_payment') {
          try {
            await PaymentRepository(firestore: _firestore)
                .commitPayment(payload);
          } on StateError {
            continue; // Retain this invoice for the gym to reconcile.
          } on FirebaseException {
            continue;
          }
        } else if (type == 'payment_record') {
          await _firestore
              .collection(FirestorePaths.payments(tenantId))
              .doc(id)
              .set(payload, SetOptions(merge: true));
        }
        await _cache.removePendingMutation(id);
      }
    } finally {
      _isSyncing = false;
    }
  }

  void dispose() {
    _sub?.cancel();
  }
}
