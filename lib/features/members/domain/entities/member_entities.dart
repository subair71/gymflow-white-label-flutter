import 'package:flutter/foundation.dart';

enum MemberStatus { active, expiring, overdue }

@immutable
class GymMember {
  final String id;
  final String name;
  final String phone;
  final String planName;
  final MemberStatus status;
  final String expiryDate;
  final int attendanceStreakDays;
  final int visitsThisMonth;

  const GymMember({
    required this.id,
    required this.name,
    required this.phone,
    required this.planName,
    required this.status,
    required this.expiryDate,
    required this.attendanceStreakDays,
    required this.visitsThisMonth,
  });

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'M';
  }
}

enum LeadStage { all, newLead, trial, followUp, converted }

@immutable
class EnquiryLead {
  final String id;
  final String name;
  final String phone;
  final String source;
  final String interest;
  final LeadStage stage;

  const EnquiryLead({
    required this.id,
    required this.name,
    required this.phone,
    required this.source,
    required this.interest,
    required this.stage,
  });

  EnquiryLead copyWith({LeadStage? stage}) {
    return EnquiryLead(
      id: id,
      name: name,
      phone: phone,
      source: source,
      interest: interest,
      stage: stage ?? this.stage,
    );
  }
}
