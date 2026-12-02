import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/gym_report.dart';

class FirestoreGymReports implements GymReports {
  final FirebaseFirestore db;
  FirestoreGymReports(this.db);
  @override
  Future<GymReport> period(String gym, DateTime today, int days) async {
    final first = DateTime(today.year, today.month, today.day - days + 1);
    final until = DateTime(today.year, today.month, today.day + 1);
    final from = first.toUtc().toIso8601String(),
        end = until.toUtc().toIso8601String();
    final tenant = db.collection('tenants').doc(gym);
    final rows = await Future.wait([
      tenant
          .collection('attendance')
          .where('checkedInAt',
              isGreaterThanOrEqualTo:
                  first.subtract(const Duration(days: 1)).toIso8601String())
          .where('checkedInAt',
              isLessThan: until.add(const Duration(days: 1)).toIso8601String())
          .get(),
      tenant
          .collection('payments')
          .where('paidAt', isGreaterThanOrEqualTo: from)
          .where('paidAt', isLessThan: end)
          .get(),
      tenant.collection('members').get()
    ]);
    final counts = List.filled(days, 0);
    final unique = <String>{};
    final totals = <String, double>{};
    for (final doc in rows[0].docs) {
      final d = doc.data();
      final date =
          DateTime.tryParse(d['checkedInAt'] as String? ?? '')?.toLocal();
      if (date == null) continue;
      final day = DateTime.utc(date.year, date.month, date.day)
          .difference(DateTime.utc(first.year, first.month, first.day))
          .inDays;
      if (day >= 0 && day < days) {
        counts[day]++;
        if (d['memberId'] is String) unique.add(d['memberId']);
      }
    }
    for (final doc in rows[1].docs) {
      final d = doc.data();
      final cur = (d['currency'] as String?)?.trim() ?? '';
      totals[cur] =
          (totals[cur] ?? 0) + ((d['amount'] as num?)?.toDouble() ?? 0);
    }
    final cutoff = today.add(const Duration(days: 7));
    final due = rows[2].docs.where((d) {
      final expiry = DateTime.tryParse(d.data()['expiryDate'] as String? ?? '');
      return expiry != null && expiry.isBefore(cutoff);
    }).length;
    return GymReport(first, until, counts.fold(0, (a, b) => a + b),
        unique.length, rows[1].size, due, totals, counts);
  }
}
