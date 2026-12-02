import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../domain/retail_repository.dart';

class FirebaseRetailRepository implements RetailRepository {
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  FirebaseRetailRepository(this.db, this.functions, this.branch);
  final String? branch;
  DocumentReference<Map<String, dynamic>> _gym(String gym) =>
      db.collection('tenants').doc(gym);
  @override
  Stream<List<RetailItem>> stock(String gym) => _gym(gym)
      .collection('facilityAssets')
      .where('kind', isEqualTo: 'stock')
      .snapshots()
      .map((s) => [
            for (final d in s.docs) RetailItem(d.id, d['label'], d['quantity'])
          ]..sort((a, b) => a.label.compareTo(b.label)));
  @override
  Stream<List<Receipt>> receipts(String gym) => _gym(gym)
      .collection('shopReceipts')
      .orderBy('at', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              Receipt(d.id, d['method'], d['currency'], d['totalMinor'],
                  (d['at'] as Timestamp).toDate(), [
                for (final v in d['items'])
                  BasketItem(RetailItem(v['asset'], v['label'], 0),
                      v['quantity'], v['unitMinor'])
              ])
          ]);
  @override
  String newReceiptId() => db.collection('tenants').doc().id;
  @override
  Future<void> checkout(
      String id, String method, List<BasketItem> basket) async {
    await functions.httpsCallable('recordRetailSale').call({
      'branch': branch,
      'id': id,
      'method': method,
      'lines': [
        for (final l in basket)
          {'asset': l.item.id, 'quantity': l.quantity, 'unitMinor': l.unitMinor}
      ]
    });
  }
}
