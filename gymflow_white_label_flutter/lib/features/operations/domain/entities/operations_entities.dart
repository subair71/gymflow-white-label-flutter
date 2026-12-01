import 'package:flutter/foundation.dart';

@immutable
class CheckInRecord {
  final String memberId;
  final String memberName;
  final String planName;
  final String statusLabel;
  final bool isExpiringSoon;
  final String timeLabel;

  const CheckInRecord({
    required this.memberId,
    required this.memberName,
    required this.planName,
    required this.statusLabel,
    required this.isExpiringSoon,
    required this.timeLabel,
  });
}

@immutable
class RenewalDueItem {
  final String memberId;
  final String memberName;
  final String planName;
  final int amount;
  final String dueBadge;
  final bool isOverdue;

  const RenewalDueItem({
    required this.memberId,
    required this.memberName,
    required this.planName,
    required this.amount,
    required this.dueBadge,
    required this.isOverdue,
  });
}

@immutable
class GymClassSession {
  final String id;
  final String title;
  final String coachName;
  final String timeSlot;
  final String floor;
  final int bookedCount;
  final int capacity;
  final bool isBookedByUser;

  const GymClassSession({
    required this.id,
    required this.title,
    required this.coachName,
    required this.timeSlot,
    required this.floor,
    required this.bookedCount,
    required this.capacity,
    this.isBookedByUser = false,
  });

  GymClassSession copyWith({int? bookedCount, bool? isBookedByUser}) {
    return GymClassSession(
      id: id,
      title: title,
      coachName: coachName,
      timeSlot: timeSlot,
      floor: floor,
      bookedCount: bookedCount ?? this.bookedCount,
      capacity: capacity,
      isBookedByUser: isBookedByUser ?? this.isBookedByUser,
    );
  }
}

@immutable
class ReminderRule {
  final String id;
  final String title;
  final String channel;
  final String description;
  final bool enabled;

  const ReminderRule({
    required this.id,
    required this.title,
    required this.channel,
    required this.description,
    required this.enabled,
  });

  ReminderRule copyWith({bool? enabled}) {
    return ReminderRule(
      id: id,
      title: title,
      channel: channel,
      description: description,
      enabled: enabled ?? this.enabled,
    );
  }
}
