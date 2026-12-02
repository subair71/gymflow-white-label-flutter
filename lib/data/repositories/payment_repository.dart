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

  Future<String> recordPaymentAndExtendMember({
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
    final memberRef = _firestore.doc(FirestorePaths.member(tenantId, memberId));
    await _firestore.runTransaction((batch) async {
      final member = await batch.get(memberRef);
      if (!member.exists) throw StateError('Member unavailable');
      final now = DateTime.now();
      final previous =
          DateTime.tryParse(member.data()?['expiryDate'] as String? ?? '');
      final newExpiry =
          (previous != null && previous.isAfter(now) ? previous : now)
              .add(Duration(days: durationDays));

      batch.set(paymentRef, {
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
        'paidAt': DateTime.now().toIso8601String(),
      });

      batch.set(
        _firestore.doc(FirestorePaths.member(tenantId, memberId)),
        {
          'planId': planId,
          'planName': planName,
          'status': 'active',
          'expiryDate': newExpiry.toIso8601String(),
        },
        SetOptions(merge: true),
      );
    });
    return paymentRef.id;
  }
}
