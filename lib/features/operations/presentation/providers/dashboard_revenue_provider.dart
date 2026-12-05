import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/firebase/firestore_paths.dart';

class DashboardRevenue {
  final double monthTotal;
  final List<double> dailyTotals;
  final List<DateTime> days;

  const DashboardRevenue(this.monthTotal, this.dailyTotals, this.days);
}

final dashboardRevenueProvider =
    StreamProvider.autoDispose<DashboardRevenue>((ref) {
  final brand = ref.watch(tenantBrandProvider);
  if (Firebase.apps.isEmpty || brand.tenantId.isEmpty) {
    return const Stream.empty();
  }
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final monthStart = DateTime(now.year, now.month);
  final days =
      List.generate(7, (i) => DateTime(now.year, now.month, now.day - 6 + i));
  final start = days.first.isBefore(monthStart) ? days.first : monthStart;
  final end = DateTime(today.year, today.month, today.day + 1);
  return FirebaseFirestore.instance
      .collection(FirestorePaths.payments(brand.tenantId))
      .where('paidAt', isGreaterThanOrEqualTo: start.toUtc().toIso8601String())
      .where('paidAt', isLessThan: end.toUtc().toIso8601String())
      .snapshots()
      .map((snapshot) {
    double monthTotal = 0;
    final totals = List<double>.filled(7, 0);
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final paid =
          DateTime.tryParse(data['paidAt'] as String? ?? '')?.toLocal();
      final amount = data['amount'];
      if (paid == null ||
          amount is! num ||
          data['currency'] != brand.currencySymbol.trim()) {
        continue;
      }
      if (!paid.isBefore(monthStart)) monthTotal += amount.toDouble();
      final index = days.indexWhere((day) =>
          day.year == paid.year &&
          day.month == paid.month &&
          day.day == paid.day);
      if (index >= 0) totals[index] += amount.toDouble();
    }
    return DashboardRevenue(monthTotal, totals, days);
  });
});
