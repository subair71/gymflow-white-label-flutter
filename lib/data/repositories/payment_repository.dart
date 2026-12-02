import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/cache/local_cache_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firestore_paths.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(firestore: FirebaseFirestore.instance);
});

class PaymentRepository {
  PaymentRepository({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  Future<({String id, bool pending})> recordPaymentAndExtendMember({
    required String tenantId,
    required String memberId,
    required String memberName,
    required String memberPhone,
    required String planId,
    required String planName,
    required double amount,
    required String currency,
    required String method, // cash | card | upi | online
    required int durationDays,
    bool sendWhatsAppReceipt = true,
  }) async {
    final paymentRef =
        _firestore.collection(FirestorePaths.payments(tenantId)).doc();
    final payload = <String, dynamic>{
      'id': paymentRef.id,
      'tenantId': tenantId,
      'memberId': memberId,
      'memberName': memberName,
      'memberPhone': memberPhone,
      'planId': planId,
      'planName': planName,
      'amount': amount,
      'currency': currency,
      'method': method,
      'sendWhatsAppReceipt': sendWhatsAppReceipt,
      'paidAt': DateTime.now().toUtc().toIso8601String(),
      'durationDays': durationDays,
    };
    final cache = LocalCacheService.instance;
    await cache.enqueueOfflineMutation({
      'id': paymentRef.id,
      'type': 'membership_payment',
      'tenantId': tenantId,
      'uid': FirebaseAuth.instance.currentUser!.uid,
      'payload': payload,
    });
    if ((await Connectivity().checkConnectivity())
        .contains(ConnectivityResult.none)) {
      return (id: paymentRef.id, pending: true);
    }
    try {
      await commitPayment(payload);
    } on FirebaseException catch (e) {
      if (['unavailable', 'deadline-exceeded', 'aborted'].contains(e.code)) {
        return (id: paymentRef.id, pending: true);
      }
      await cache.removePendingMutation(paymentRef.id);
      rethrow;
    } on StateError {
      await cache.removePendingMutation(paymentRef.id);
      rethrow;
    }
    await cache.removePendingMutation(paymentRef.id);
    return (id: paymentRef.id, pending: false);
  }

  Future<void> commitPayment(Map<String, dynamic> payload) async {
    final tenantId = payload['tenantId'] as String;
    final invoice = _firestore
        .collection(FirestorePaths.payments(tenantId))
        .doc(payload['id'] as String);
    final member = _firestore
        .doc(FirestorePaths.member(tenantId, payload['memberId'] as String));
    await _firestore.runTransaction((tx) async {
      if ((await tx.get(invoice)).exists) return;
      final record = await tx.get(member);
      if (!record.exists) throw StateError('Member no longer exists');
      final paidAt = DateTime.parse(payload['paidAt'] as String);
      final previous =
          DateTime.tryParse(record.data()?['expiryDate'] as String? ?? '');
      final start =
          previous != null && previous.isAfter(paidAt) ? previous : paidAt;
      final expiry = start.add(Duration(days: payload['durationDays'] as int));
      tx.set(invoice, payload);
      tx.update(member, {
        'planId': payload['planId'],
        'planName': payload['planName'],
        'status': 'active',
        'expiryDate': expiry.toIso8601String()
      });
    });
  }
}
