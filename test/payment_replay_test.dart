import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymflow_white_label/data/repositories/payment_repository.dart';

void main() {
  test('replaying one offline invoice extends the existing membership once',
      () async {
    final db = FakeFirebaseFirestore();
    final repo = PaymentRepository(firestore: db);
    final member = db.doc('tenants/alpha/members/member');
    await member.set({'expiryDate': '2026-12-15T00:00:00.000Z'});
    final payment = {
      'tenantId': 'alpha',
      'memberId': 'member',
      'id': 'invoice',
      'planName': 'Monthly',
      'planId': 'monthly',
      'durationDays': 30,
      'paidAt': '2026-12-02T00:00:00.000Z',
      'amount': 300,
    };
    await repo.commitPayment(payment);
    await repo.commitPayment(payment);
    expect((await member.get()).get('expiryDate'), '2027-01-14T00:00:00.000Z');
    expect(
        (await db.collection('tenants/alpha/payments').get()).docs.length, 1);
  });
}
