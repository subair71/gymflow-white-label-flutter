import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/facility_repository.dart';

class FirestoreFacilityRepository implements FacilityRepository {
  final FirebaseFirestore db;
  FirestoreFacilityRepository(this.db);
  CollectionReference<Map<String, dynamic>> _items(String gym) =>
      db.collection('tenants').doc(gym).collection('facilityAssets');
  @override
  String newOperationId() => db.collection('tenants').doc().id;
  @override
  Stream<List<FacilityAsset>> watch(String gym, FacilityKind kind) =>
      _items(gym).where('kind', isEqualTo: kind.name).snapshots().map((q) {
        final assets = q.docs
            .map((d) => FacilityAsset(
                d.id,
                kind,
                d.get('label'),
                d.get('status'),
                d.get('note'),
                d.get('quantity'),
                d.get('reorder')))
            .toList();
        return assets..sort((a, b) => a.label.compareTo(b.label));
      });
  @override
  Future<void> add(String gym, FacilityKind kind, String name, int quantity,
      int reorder) async {
    await _items(gym).add({
      'kind': kind.name,
      'label': name,
      'status': kind.initial,
      'note': '',
      'quantity': quantity,
      'reorder': reorder
    });
  }

  @override
  Future<void> update(
      String gym, FacilityAsset asset, String status, String note) async {
    final doc = _items(gym).doc(asset.id);
    await db.runTransaction((tx) async {
      final snap = await tx.get(doc);
      if (snap.get('status') != asset.status ||
          snap.get('note') != asset.note) {
        throw StateError('This asset changed. Open the latest record.');
      }
      tx.update(doc, {'status': status, 'note': note});
    });
  }

  @override
  Future<void> adjustStock(String gym, FacilityAsset asset, int delta,
      String reference, String operationId) async {
    final doc = _items(gym).doc(asset.id);
    final movement = doc.collection('movements').doc(operationId);
    await db.runTransaction((tx) async {
      if ((await tx.get(movement)).exists) return;
      final old = await tx.get(doc);
      final next = (old.get('quantity') as int) + delta;
      if (next < 0) throw StateError('Insufficient stock.');
      tx.update(doc, {'quantity': next});
      tx.set(movement, {
        'delta': delta,
        'reference': reference,
        'at': FieldValue.serverTimestamp()
      });
    });
  }
}
