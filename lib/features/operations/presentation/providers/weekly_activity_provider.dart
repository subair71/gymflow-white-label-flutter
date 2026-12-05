import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/firebase/firestore_paths.dart';

class WeeklyActivity {
  const WeeklyActivity(this.days, this.visits, this.unique);
  final List<DateTime> days;
  final List<int> visits, unique;

  factory WeeklyActivity.fromRecords(
      DateTime today, Iterable<Map<String, dynamic>> records) {
    final days = List.generate(
        7, (i) => DateTime(today.year, today.month, today.day - 6 + i));
    final visits = List.filled(7, 0);
    final members = List.generate(7, (_) => <String>{});
    for (final record in records) {
      final raw = record['checkedInAt'];
      final date = raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
      if (date == null) continue;
      final day = days.indexWhere((d) =>
          d.year == date.year && d.month == date.month && d.day == date.day);
      if (day < 0) continue;
      visits[day]++;
      final member = record['memberId'];
      if (member is String && member.isNotEmpty) members[day].add(member);
    }
    return WeeklyActivity(days, visits, members.map((s) => s.length).toList());
  }
}

final weeklyActivityProvider =
    StreamProvider.autoDispose<WeeklyActivity>((ref) {
  final gym = ref.watch(tenantBrandProvider).tenantId;
  final today = DateTime.now();
  final start = DateTime(today.year, today.month, today.day - 6);
  return FirebaseFirestore.instance
      .collection(FirestorePaths.attendance(gym))
      .where('checkedInAt', isGreaterThanOrEqualTo: start.toIso8601String())
      .snapshots()
      .map((snap) =>
          WeeklyActivity.fromRecords(today, snap.docs.map((d) => d.data())));
});
