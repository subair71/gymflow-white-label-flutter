import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/workspace_session.dart';
import '../data/firestore_facility_repository.dart';
import '../domain/facility_repository.dart';

final facilitiesRepositoryProvider = Provider<FacilityRepository>(
    (ref) => FirestoreFacilityRepository(FirebaseFirestore.instance));
final facilityKindProvider =
    StateProvider.autoDispose<FacilityKind>((ref) => FacilityKind.equipment);
final facilitiesProvider =
    StreamProvider.autoDispose<List<FacilityAsset>>((ref) {
  final id = ref.watch(workspaceSessionProvider).tenantId;
  if (id == null) return Stream.value([]);
  return ref
      .watch(facilitiesRepositoryProvider)
      .watch(id, ref.watch(facilityKindProvider));
});
