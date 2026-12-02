import '../../training/presentation/training_providers.dart';
import '../../training/domain/training_journal.dart';
import '../data/firestore_assessment_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/workspace_session.dart';
import '../data/firestore_coaching_repository.dart';
import '../domain/coaching_repository.dart';

final coachingRepoProvider = Provider<CoachingRepository>(
    (ref) => FirestoreCoachingRepository(FirebaseFirestore.instance));
typedef ClientRef = ({String gym, String member});
final clientPlanProvider = StreamProvider.autoDispose
    .family<ClientPlan?, ClientRef>(
        (ref, k) => ref.watch(coachingRepoProvider).watchPlan(k.gym, k.member));
final clientMessagesProvider = StreamProvider.autoDispose
    .family<List<CoachingMessage>, ClientRef>(
        (ref, k) => ref.watch(coachingRepoProvider).messages(k.gym, k.member));
final assignedClientsProvider =
    StreamProvider.autoDispose<List<ClientPlan>>((ref) {
  final s = ref.watch(workspaceSessionProvider);
  if (s.tenantId == null || s.uid == null) return Stream.value([]);
  return ref.watch(coachingRepoProvider).watchClients(s.tenantId!, s.uid!);
});

final assessmentRepositoryProvider = Provider<AssessmentRepository>(
    (ref) => FirestoreAssessments(FirebaseFirestore.instance));
final clientAssessments = StreamProvider.autoDispose
    .family<List<CoachAssessment>, ClientRef>((ref, k) =>
        ref.watch(assessmentRepositoryProvider).watch(k.gym, k.member));

final sharedClientJournal = StreamProvider.autoDispose
    .family<List<TrainingEntry>, ClientRef>((ref, k) =>
        ref.watch(trainingJournalProvider).sharedWithCoach(k.gym, k.member));
