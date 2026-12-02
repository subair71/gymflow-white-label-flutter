import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/work_order_repository.dart';

class FirestoreWorkOrders implements WorkOrderRepository {
  final FirebaseFirestore db;
  FirestoreWorkOrders(this.db);
  DocumentReference<Map<String, dynamic>> _gym(String gym) =>
      db.collection('tenants').doc(gym);
  @override
  Stream<List<WorkOrder>> watch(String gym) => _gym(gym)
      .collection('workOrders')
      .orderBy('openedAt', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              WorkOrder(d.id, d['asset'], d['label'], d['issue'], d['assigned'],
                  d['status'], (d['inspection'] as Timestamp).toDate())
          ]);
  @override
  Future<void> open(String gym, String asset, String label, String issue,
      String assigned, DateTime inspection) async {
    final base = _gym(gym),
        equipment = base.collection('facilityAssets').doc(asset),
        ticket = base.collection('workOrders').doc();
    await db.runTransaction((tx) async {
      final current = await tx.get(equipment);
      if (!current.exists ||
          current['kind'] != 'equipment' ||
          current.data()?['workOrder'] != null) {
        throw StateError('Equipment already has an open work order.');
      }
      tx.set(ticket, {
        'asset': asset,
        'label': label,
        'issue': issue,
        'assigned': assigned,
        'inspection': Timestamp.fromDate(inspection),
        'status': 'Open',
        'openedAt': FieldValue.serverTimestamp()
      });
      tx.update(
          equipment, {'status': 'Out of service', 'workOrder': ticket.id});
    });
  }

  @override
  Future<void> advance(String gym, WorkOrder ticket) async {
    final base = _gym(gym),
        doc = base.collection('workOrders').doc(ticket.id),
        equipment = base.collection('facilityAssets').doc(ticket.asset);
    await db.runTransaction((tx) async {
      final current = await tx.get(doc);
      if (!current.exists || current['status'] != ticket.status) return;
      if (ticket.status == 'Open') {
        tx.update(doc, {'status': 'In progress'});
        return;
      }
      if (ticket.status == 'In progress') {
        final e = await tx.get(equipment);
        if (e.data()?['workOrder'] != ticket.id) {
          throw StateError('Equipment changed.');
        }
        tx.update(doc, {'status': 'Resolved'});
        tx.update(
            equipment, {'status': 'Ready', 'workOrder': FieldValue.delete()});
      }
    });
  }
}
