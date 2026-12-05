import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cache/local_cache_service.dart';
import '../../../../core/config/tenant_brand_config.dart';
import '../../data/repositories/growth_repository_impl.dart';
import '../../domain/entities/growth_entities.dart';
import '../../domain/repositories/growth_repository.dart';

final growthRepositoryProvider = Provider<GrowthRepository>((ref) {
  return GrowthRepositoryImpl();
});

final billingTabIndexProvider = StateProvider<int>((ref) => 0);
final plansListProvider = Provider<List<MembershipPlan>>((ref) {
  return ref.read(growthRepositoryProvider).fetchPlans();
});

class TrainersNotifier extends Notifier<List<TrainerCoach>> {
  TrainersNotifier({this.preview = false});
  final bool preview;

  @override
  List<TrainerCoach> build() {
    return ref.read(growthRepositoryProvider).fetchTrainers();
  }

  void assignClient(String trainerId) {
    TrainerCoach? updated;
    state = [
      for (final t in state)
        if (t.id == trainerId && t.activeClients < t.maxClients)
          (updated = t.copyWith(activeClients: t.activeClients + 1))
        else
          t,
    ];
    if (updated != null && !preview && Firebase.apps.isNotEmpty) {
      final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
      FirebaseFirestore.instance
          .collection('tenants/$tenantId/trainers')
          .doc(trainerId)
          .set({'activeClients': updated.activeClients},
              SetOptions(merge: true));
    }
  }
}

final trainersProvider = NotifierProvider<TrainersNotifier, List<TrainerCoach>>(
  TrainersNotifier.new,
);

final eventsListProvider = Provider<List<GymEventItem>>((ref) {
  final gymName = ref.watch(tenantBrandProvider).gymName;
  return ref.read(growthRepositoryProvider).fetchEvents(gymName);
});
