import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../../core/router/workspace_session.dart';
import '../domain/class_repository.dart';
import '../data/firebase_class_repository.dart';

final classRepositoryProvider = Provider<ClassRepository>((ref) =>
    FirebaseClassRepository(
        FirebaseFirestore.instance,
        FirebaseFunctions.instance,
        ref.watch(workspaceSessionProvider.select((s) => s.tenantId))));
final timetableProvider = StreamProvider.autoDispose<List<GymClass>>((ref) {
  final gym = ref.watch(workspaceSessionProvider).tenantId;
  if (gym == null) return Stream.value([]);
  final now = DateTime.now();
  return ref
      .watch(classRepositoryProvider)
      .upcoming(gym, DateTime(now.year, now.month, now.day));
});
final seatProvider = StreamProvider.autoDispose
    .family<ClassSeat?, ({String gym, String id, String member})>((ref, k) =>
        ref.watch(classRepositoryProvider).ownSeat(k.gym, k.id, k.member));
final rosterProvider = StreamProvider.autoDispose
    .family<List<ClassSeat>, ({String gym, String id})>(
        (ref, k) => ref.watch(classRepositoryProvider).roster(k.gym, k.id));
final timetableDayProvider = StateProvider.autoDispose<int?>((ref) => null);
