import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/tenant_brand_config.dart';
import '../../data/repositories/member_repository_impl.dart';
import '../../domain/entities/member_entities.dart';
import '../../domain/repositories/member_repository.dart';

final memberRepositoryProvider = Provider<MemberRepository>((ref) {
  return MemberRepositoryImpl();
});

final memberSearchQueryProvider = StateProvider<String>((ref) => '');
final memberStatusFilterProvider = StateProvider<MemberStatus?>((ref) => null);
final leadStageFilterProvider =
    StateProvider<LeadStage>((ref) => LeadStage.all);
final digitalPassFrozenProvider = StateProvider<bool>((ref) => false);
final digitalPassTokenNonceProvider = StateProvider<int>((ref) => 1);

final membersListProvider = Provider<List<GymMember>>((ref) {
  final prefix = ref.watch(tenantBrandProvider).memberIdPrefix;
  final query = ref.watch(memberSearchQueryProvider).toLowerCase();
  final filter = ref.watch(memberStatusFilterProvider);
  final all = ref.read(memberRepositoryProvider).fetchMembers(prefix);

  return all.where((m) {
    final matchesFilter = filter == null || m.status == filter;
    final matchesQuery = query.isEmpty ||
        m.name.toLowerCase().contains(query) ||
        m.id.toLowerCase().contains(query) ||
        m.phone.contains(query);
    return matchesFilter && matchesQuery;
  }).toList();
});

class LeadsNotifier extends Notifier<List<EnquiryLead>> {
  @override
  List<EnquiryLead> build() {
    return ref.read(memberRepositoryProvider).fetchLeads();
  }

  void convertLead(String leadId) {
    state = [
      for (final lead in state)
        if (lead.id == leadId) lead.copyWith(stage: LeadStage.converted) else lead,
    ];
  }
}

final leadsProvider =
    NotifierProvider<LeadsNotifier, List<EnquiryLead>>(LeadsNotifier.new);
