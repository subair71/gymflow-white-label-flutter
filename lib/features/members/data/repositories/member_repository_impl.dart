import '../../domain/entities/member_entities.dart';
import '../../domain/repositories/member_repository.dart';

class MemberRepositoryImpl implements MemberRepository {
  @override
  List<GymMember> fetchMembers(String prefix) {
    return [
      GymMember(
        id: '$prefix-1042',
        name: 'Arjun Menon',
        phone: '+91 98470 11223',
        planName: 'Annual Strength',
        status: MemberStatus.active,
        expiryDate: '15 Oct 2027',
        attendanceStreakDays: 14,
        visitsThisMonth: 22,
      ),
      GymMember(
        id: '$prefix-1189',
        name: 'Sneha Nair',
        phone: '+91 98471 44556',
        planName: 'Quarterly Cardio',
        status: MemberStatus.active,
        expiryDate: '12 Feb 2027',
        attendanceStreakDays: 9,
        visitsThisMonth: 18,
      ),
      GymMember(
        id: '$prefix-0924',
        name: 'Muhammed Shafi',
        phone: '+91 97450 88991',
        planName: 'PT + Strength',
        status: MemberStatus.expiring,
        expiryDate: '04 Dec 2026',
        attendanceStreakDays: 6,
        visitsThisMonth: 15,
      ),
      GymMember(
        id: '$prefix-1019',
        name: 'Fathima Nasrin',
        phone: '+91 94471 33445',
        planName: 'Quarterly Cardio',
        status: MemberStatus.overdue,
        expiryDate: '28 Nov 2026',
        attendanceStreakDays: 0,
        visitsThisMonth: 11,
      ),
    ];
  }

  @override
  List<EnquiryLead> fetchLeads() {
    return const [
      EnquiryLead(
        id: 'ld_1',
        name: 'Nikhil Thomas',
        phone: '+91 98950 22114',
        source: 'Instagram Bio',
        interest: 'Annual Strength',
        stage: LeadStage.trial,
      ),
      EnquiryLead(
        id: 'ld_2',
        name: 'Anjali Krishna',
        phone: '+91 96330 77889',
        source: 'Walk-in',
        interest: 'PT + Weight Loss',
        stage: LeadStage.newLead,
      ),
      EnquiryLead(
        id: 'ld_3',
        name: 'Riyas K',
        phone: '+91 98460 55443',
        source: 'Google Maps',
        interest: 'Monthly General',
        stage: LeadStage.followUp,
      ),
    ];
  }
}
