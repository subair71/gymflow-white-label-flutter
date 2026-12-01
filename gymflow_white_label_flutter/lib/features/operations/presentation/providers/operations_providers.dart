import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/tenant_brand_config.dart';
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

class CheckInNotifier extends Notifier<List<CheckInRecord>> {
  @override
  List<CheckInRecord> build() {
    final prefix = ref.watch(tenantBrandProvider).memberIdPrefix;
    return ref.read(operationsRepositoryProvider).fetchRecentCheckIns(prefix);
  }

  void checkInMember(String memberIdOrName) {
    final prefix = ref.read(tenantBrandProvider).memberIdPrefix;
    final clean = memberIdOrName.trim();
    if (clean.isEmpty) return;
    final newRecord = CheckInRecord(
      memberId: clean.startsWith(prefix) ? clean : '$prefix-1408',
      memberName: clean.startsWith(prefix) ? 'Verified Member' : clean,
      planName: 'Active Membership',
      statusLabel: 'Checked in',
      isExpiringSoon: false,
      timeLabel: 'Just now',
    );
    state = [newRecord, ...state];
    ref.read(lastVerifiedMemberProvider.notifier).state = newRecord.memberName;
  }
}

final checkInsProvider =
    NotifierProvider<CheckInNotifier, List<CheckInRecord>>(CheckInNotifier.new);

class RenewalsDueNotifier extends Notifier<List<RenewalDueItem>> {
  @override
  List<RenewalDueItem> build() {
    return ref.read(operationsRepositoryProvider).fetchRenewalsDue();
  }

  void markRenewed(String memberId) {
    state = state.where((e) => e.memberId != memberId).toList();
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
