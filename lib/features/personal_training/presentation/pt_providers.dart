import '../../../core/router/workspace_session.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/firebase_pt_repository.dart';
import '../domain/pt_repository.dart';

final ptRepositoryProvider = Provider<PtRepository>((ref) =>
    FirebasePtRepository(FirebaseFirestore.instance, FirebaseFunctions.instance,
        ref.watch(workspaceSessionProvider.select((s) => s.tenantId))));
typedef PtMember = ({String gym, String member});
final ptTimetable =
    StreamProvider.autoDispose.family<List<PtSlot>, String>((ref, gym) {
  final today = DateTime.now();
  return ref.watch(ptRepositoryProvider).timetable(
      gym,
      DateTime(today.year, today.month, today.day)
          .subtract(const Duration(days: 7)));
});
final ptBalance = StreamProvider.autoDispose.family<PtPackage?, PtMember>(
    (ref, k) => ref.watch(ptRepositoryProvider).balance(k.gym, k.member));
final ptBooked = StreamProvider.autoDispose.family<Set<String>, PtMember>(
    (ref, k) => ref.watch(ptRepositoryProvider).booked(k.gym, k.member));
final ptAttendee = StreamProvider.autoDispose
    .family<String?, ({String gym, String slot})>(
        (ref, k) => ref.watch(ptRepositoryProvider).attendee(k.gym, k.slot));
