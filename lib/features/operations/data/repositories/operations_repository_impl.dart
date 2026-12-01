import '../../domain/entities/operations_entities.dart';
import '../../domain/repositories/operations_repository.dart';

class OperationsRepositoryImpl implements OperationsRepository {
  @override
  List<CheckInRecord> fetchRecentCheckIns(String prefix) {
    return [
      CheckInRecord(
        memberId: '$prefix-1042',
        memberName: 'Arjun Menon',
        planName: 'Annual Strength',
        statusLabel: 'Active',
        isExpiringSoon: false,
        timeLabel: '06:42 AM',
      ),
      CheckInRecord(
        memberId: '$prefix-1189',
        memberName: 'Sneha Nair',
        planName: 'Quarterly Cardio',
        statusLabel: 'Active',
        isExpiringSoon: false,
        timeLabel: '06:35 AM',
      ),
      CheckInRecord(
        memberId: '$prefix-0924',
        memberName: 'Muhammed Shafi',
        planName: 'PT + Strength',
        statusLabel: 'Due in 3d',
        isExpiringSoon: true,
        timeLabel: '06:21 AM',
      ),
      CheckInRecord(
        memberId: '$prefix-1305',
        memberName: 'Deepak Varghese',
        planName: 'Monthly General',
        statusLabel: 'Active',
        isExpiringSoon: false,
        timeLabel: '06:10 AM',
      ),
    ];
  }

  @override
  List<RenewalDueItem> fetchRenewalsDue() {
    return const [
      RenewalDueItem(
        memberId: '1088',
        memberName: 'Rahul Krishnan',
        planName: 'Monthly Strength',
        amount: 1500,
        dueBadge: 'In 2d',
        isOverdue: false,
      ),
      RenewalDueItem(
        memberId: '1019',
        memberName: 'Fathima Nasrin',
        planName: 'Quarterly Cardio',
        amount: 2400,
        dueBadge: '2d overdue',
        isOverdue: true,
      ),
      RenewalDueItem(
        memberId: '1102',
        memberName: 'Akhil Dev',
        planName: 'PT + Strength',
        amount: 2500,
        dueBadge: 'Today',
        isOverdue: false,
      ),
    ];
  }

  @override
  List<GymClassSession> fetchScheduleForDay(int dayIndex) {
    return [
      const GymClassSession(
        id: 'cls_1',
        title: 'Morning HIIT & Conditioning',
        coachName: 'Vishnu Raj',
        timeSlot: '06:00 AM · 45 min',
        floor: 'Main Floor',
        bookedCount: 16,
        capacity: 20,
        isBookedByUser: true,
      ),
      const GymClassSession(
        id: 'cls_2',
        title: 'Olympic Lifting Technique',
        coachName: 'Sandeep Kumar',
        timeSlot: '07:30 AM · 60 min',
        floor: 'Power Rack Zone',
        bookedCount: 12,
        capacity: 12,
      ),
      GymClassSession(
        id: 'cls_3',
        title: dayIndex.isEven ? 'Core & Mobility Flow' : 'Kettlebell Metcon',
        coachName: 'Kavya Ramesh',
        timeSlot: '05:30 PM · 45 min',
        floor: 'Studio B',
        bookedCount: 9,
        capacity: 18,
      ),
    ];
  }

  @override
  List<ReminderRule> fetchReminderRules() {
    return const [
      ReminderRule(
        id: 'rem_1',
        title: '3-Day Expiry Nudge',
        channel: 'WhatsApp',
        description: 'Auto-send payment link 3 days before plan ends',
        enabled: true,
      ),
      ReminderRule(
        id: 'rem_2',
        title: 'Overdue Access Warning',
        channel: 'SMS + Push',
        description: 'Notify member when dues exceed 2 days',
        enabled: true,
      ),
      ReminderRule(
        id: 'rem_3',
        title: 'Class Waitlist Promotion',
        channel: 'Push',
        description: 'Alert next member when a booked spot opens',
        enabled: false,
      ),
    ];
  }
}
