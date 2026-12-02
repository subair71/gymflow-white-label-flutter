import '../data/firestore_workouts.dart';
import '../domain/workout_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/router/workspace_session.dart';
import '../data/firestore_training_journal.dart';
import '../domain/training_journal.dart';

final trainingJournalProvider = Provider<TrainingJournal>(
    (ref) => FirestoreTrainingJournal(FirebaseFirestore.instance));
final trainingEntriesProvider =
    StreamProvider.autoDispose<List<TrainingEntry>>((ref) {
  final s = ref.watch(workspaceSessionProvider);
  if (!s.active ||
      s.role != 'member' ||
      s.memberId == null ||
      s.tenantId == null) {
    return Stream.value([]);
  }
  return ref.watch(trainingJournalProvider).watch(s.tenantId!, s.memberId!);
});

/// Elapsed time is independent of repaint frequency and app lifecycle.
class RestClock {
  final Stopwatch _elapsed = Stopwatch();
  Duration target;
  RestClock(this.target);
  Duration get remaining {
    final left = target - _elapsed.elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  bool get running => _elapsed.isRunning;
  void start() => _elapsed.start();
  void pause() => _elapsed.stop();
  void extend() => target += const Duration(seconds: 15);
}

final workoutRepoProvider = Provider<WorkoutRepository>(
    (ref) => FirestoreWorkouts(FirebaseFirestore.instance));
final workoutsProvider = StreamProvider.autoDispose((ref) {
  final s = ref.watch(workspaceSessionProvider);
  if (s.memberId == null || s.tenantId == null) {
    return Stream.value(<WorkoutSession>[]);
  }
  return ref.watch(workoutRepoProvider).history(s.tenantId!, s.memberId!);
});
