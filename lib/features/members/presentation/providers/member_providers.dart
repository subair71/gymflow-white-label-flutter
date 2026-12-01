import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/cache/local_cache_service.dart';
import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/firebase/firestore_paths.dart';
import '../../../../data/models/member_model.dart';
import '../../../../data/repositories/member_repository.dart' as firestore_repo;
import '../../data/repositories/member_repository_impl.dart';
import '../../domain/entities/member_entities.dart';
import '../../domain/repositories/member_repository.dart';

final memberRepositoryProvider = Provider<MemberRepository>((ref) {
  return MemberRepositoryImpl();
});

final firestoreMembersStreamProvider = StreamProvider<List<MemberModel>>((ref) {
  if (Firebase.apps.isEmpty) {
    return const Stream.empty();
  }
  final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
  return ref.watch(firestore_repo.memberRepositoryProvider).watchMembers(tenantId);
});

final memberSearchQueryProvider = StateProvider<String>((ref) => '');
final memberStatusFilterProvider = StateProvider<MemberStatus?>((ref) => null);
final leadStageFilterProvider =
    StateProvider<LeadStage>((ref) => LeadStage.all);
final digitalPassFrozenProvider = StateProvider<bool>((ref) => false);
final digitalPassTokenNonceProvider = StateProvider<int>((ref) => 1);

MemberStatus _mapMemberStatus(String status) {
  switch (status) {
    case 'expiring':
      return MemberStatus.expiring;
    case 'expired':
    case 'overdue':
    case 'frozen':
      return MemberStatus.overdue;
    default:
      return MemberStatus.active;
  }
}

final membersListProvider = Provider<List<GymMember>>((ref) {
  final prefix = ref.watch(tenantBrandProvider).memberIdPrefix;
  final query = ref.watch(memberSearchQueryProvider).toLowerCase();
  final filter = ref.watch(memberStatusFilterProvider);
  final remote = ref.watch(firestoreMembersStreamProvider).valueOrNull;
  final all = (remote != null && remote.isNotEmpty)
      ? remote
          .map(
            (m) => GymMember(
              id: m.id,
              name: m.fullName,
              phone: m.phone,
              planName: m.planName,
              status: _mapMemberStatus(m.status),
              expiryDate: DateFormat('dd MMM yyyy').format(m.expiryDate),
              attendanceStreakDays: 0,
              visitsThisMonth: 0,
            ),
          )
          .toList()
      : ref.read(memberRepositoryProvider).fetchMembers(prefix);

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
    if (Firebase.apps.isNotEmpty) {
      final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
      FirebaseFirestore.instance
          .collection(FirestorePaths.enquiries(tenantId))
          .doc(leadId)
          .set({'stage': 'converted'}, SetOptions(merge: true));
    }
  }
}

final leadsProvider =
    NotifierProvider<LeadsNotifier, List<EnquiryLead>>(LeadsNotifier.new);
