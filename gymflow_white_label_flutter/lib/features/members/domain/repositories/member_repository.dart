import '../entities/member_entities.dart';

abstract interface class MemberRepository {
  List<GymMember> fetchMembers(String prefix);
  List<EnquiryLead> fetchLeads();
}
