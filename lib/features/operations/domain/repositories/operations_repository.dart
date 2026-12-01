import '../entities/operations_entities.dart';

abstract interface class OperationsRepository {
  List<CheckInRecord> fetchRecentCheckIns(String prefix);
  List<RenewalDueItem> fetchRenewalsDue();
  List<GymClassSession> fetchScheduleForDay(int dayIndex);
  List<ReminderRule> fetchReminderRules();
}
