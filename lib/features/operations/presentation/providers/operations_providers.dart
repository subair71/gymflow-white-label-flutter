import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/cache/local_cache_service.dart';
import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/firebase/firestore_paths.dart';
import '../../../../data/repositories/attendance_repository.dart';
import '../../../members/presentation/providers/member_providers.dart';
import '../../data/repositories/operations_repository_impl.dart';
import '../../domain/entities/operations_entities.dart';
import '../../domain/repositories/operations_repository.dart';

final operationsRepositoryProvider = Provider<OperationsRepository>((ref) {
  return OperationsRepositoryImpl();
});

final overviewSearchQueryProvider = StateProvider<String>((ref) => '');
final selectedScheduleDayProvider = StateProvider<int>((ref) => 0);
final scannerTorchEnabledProvider = StateProvider<bool>((ref) => false);
final manualCheckInInputProvider = StateProvider<String>((ref) => '');
final lastVerifiedMemberProvider =
    StateProvider<String>((ref) => 'Arjun Menon');

final firestoreCheckInsStreamProvider = StreamProvider<List<CheckInRecord>>((ref) {
  if (Firebase.apps.isEmpty) {
    return const Stream.empty();
  }
  final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
  return FirebaseFirestore.instance
      .collection(FirestorePaths.attendance(tenantId))
      .orderBy('checkedInAt', descending: true)
      .limit(25)
      .snapshots()
      .map((snap) {
    return snap.docs.map((doc) {
      final d = doc.data();
      final checkedAt = DateTime.tryParse(d['checkedInAt'] as String? ?? '');
      final timeLabel = checkedAt != null
          ? DateFormat('hh:mm a').format(checkedAt)
          : 'Just now';
      return CheckInRecord(
        memberId: d['memberId'] as String? ?? doc.id,
        memberName: d['memberName'] as String? ?? 'Member',
        planName: (d['method'] as String? ?? 'qr').toUpperCase(),
        statusLabel: 'Checked in',
        isExpiringSoon: false,
        timeLabel: timeLabel,
      );
    }).toList();
  });
});

class CheckInNotifier extends Notifier<List<CheckInRecord>> {
  @override
  List<CheckInRecord> build() {
    final remote = ref.watch(firestoreCheckInsStreamProvider).valueOrNull;
    if (remote != null && remote.isNotEmpty) {
      return remote;
    }
    final prefix = ref.watch(tenantBrandProvider).memberIdPrefix;
    return ref.read(operationsRepositoryProvider).fetchRecentCheckIns(prefix);
  }

  void checkInMember(String memberIdOrName) {
    final prefix = ref.read(tenantBrandProvider).memberIdPrefix;
    final clean = memberIdOrName.trim();
    if (clean.isEmpty) return;
    final memberId = clean.startsWith(prefix) ? clean : '$prefix-1408';
    final memberName = clean.startsWith(prefix) ? 'Verified Member' : clean;
    final newRecord = CheckInRecord(
      memberId: memberId,
      memberName: memberName,
      planName: 'Active Membership',
      statusLabel: 'Checked in',
      isExpiringSoon: false,
      timeLabel: 'Just now',
    );
    state = [newRecord, ...state];
    ref.read(lastVerifiedMemberProvider.notifier).state = newRecord.memberName;

    if (Firebase.apps.isNotEmpty) {
      final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
      ref.read(attendanceRepositoryProvider).recordCheckIn(
            tenantId: tenantId,
            memberId: memberId,
            memberName: memberName,
            method: clean.startsWith(prefix) ? 'qr' : 'manual',
          );
    }
  }
}

final checkInsProvider =
    NotifierProvider<CheckInNotifier, List<CheckInRecord>>(CheckInNotifier.new);

class RenewalsDueNotifier extends Notifier<List<RenewalDueItem>> {
  @override
  List<RenewalDueItem> build() {
    final remoteMembers = ref.watch(firestoreMembersStreamProvider).valueOrNull;
    if (remoteMembers != null && remoteMembers.isNotEmpty) {
      final now = DateTime.now();
      final upcoming = remoteMembers
          .where((m) => m.expiryDate.difference(now).inDays <= 7)
          .map((m) {
        final daysLeft = m.expiryDate.difference(now).inDays;
        return RenewalDueItem(
          memberId: m.id,
          memberName: m.fullName,
          planAndDueLabel: daysLeft < 0
              ? '${m.planName} · Overdue ${daysLeft.abs()}d'
              : '${m.planName} · Due in ${daysLeft}d',
          amount: 1499,
          isOverdue: daysLeft < 0,
        );
      }).toList();
      if (upcoming.isNotEmpty) return upcoming;
    }
    return ref.read(operationsRepositoryProvider).fetchRenewalsDue();
  }

  void markRenewed(String memberId) {
    state = state.where((e) => e.memberId != memberId).toList();
    if (Firebase.apps.isNotEmpty) {
      final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
      FirebaseFirestore.instance
          .doc(FirestorePaths.member(tenantId, memberId))
          .set({'status': 'active'}, SetOptions(merge: true));
    }
  }
}

final renewalsDueProvider =
    NotifierProvider<RenewalsDueNotifier, List<RenewalDueItem>>(
  RenewalsDueNotifier.new,
);

class ScheduleNotifier extends Notifier<List<GymClassSession>> {
  @override
  List<GymClassSession> build() {
    final day = ref.watch(selectedScheduleDayProvider);
    return ref.read(operationsRepositoryProvider).fetchScheduleForDay(day);
  }

  void toggleBooking(String sessionId) {
    state = [
      for (final s in state)
        if (s.id == sessionId)
          s.copyWith(
            isBookedByUser: !s.isBookedByUser,
            bookedCount: s.isBookedByUser
                ? (s.bookedCount - 1).clamp(0, s.capacity)
                : (s.bookedCount + 1).clamp(0, s.capacity),
          )
        else
          s,
    ];
  }
}

final scheduleProvider =
    NotifierProvider<ScheduleNotifier, List<GymClassSession>>(
  ScheduleNotifier.new,
);

class ReminderRulesNotifier extends Notifier<List<ReminderRule>> {
  @override
  List<ReminderRule> build() {
    return ref.read(operationsRepositoryProvider).fetchReminderRules();
  }

  void toggleRule(String id, bool value) {
    state = [
      for (final r in state)
        if (r.id == id) r.copyWith(enabled: value) else r,
    ];
  }
}

final reminderRulesProvider =
    NotifierProvider<ReminderRulesNotifier, List<ReminderRule>>(
  ReminderRulesNotifier.new,
);
