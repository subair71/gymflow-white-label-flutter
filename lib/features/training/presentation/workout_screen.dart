import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/workspace_session.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../../coaching/presentation/coaching_screen.dart';
import '../data/firestore_workouts.dart';
import '../domain/workout_repository.dart';
import 'training_screen.dart';
import 'training_providers.dart';

final workoutRepoProvider = Provider<WorkoutRepository>(
    (ref) => FirestoreWorkouts(FirebaseFirestore.instance));
final workoutsProvider = StreamProvider.autoDispose((ref) {
  final s = ref.watch(workspaceSessionProvider);
  if (s.memberId == null || s.tenantId == null) {
    return Stream.value(<WorkoutSession>[]);
  }
  return ref.watch(workoutRepoProvider).history(s.tenantId!, s.memberId!);
});
const movements = [
  (name: 'Cable row', equipment: 'Cable machine', focus: 'Upper back'),
  (name: 'Dumbbell row', equipment: 'Dumbbells', focus: 'Upper back'),
  (name: 'Bench press', equipment: 'Barbell and bench', focus: 'Chest'),
  (name: 'Farmer’s carry', equipment: 'Kettlebells', focus: 'Grip'),
  (name: 'Goblet squat', equipment: 'Dumbbell', focus: 'Lower body'),
  (name: 'Push-up', equipment: 'Bodyweight', focus: 'Chest'),
];

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});
  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutState();
}

class _WorkoutState extends ConsumerState<WorkoutScreen> {
  bool busy = false;
  String? error;
  Future<void> act(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await task();
    } catch (_) {
      if (mounted) {
        setState(() => error =
            'Could not update the session. Check your connection and retry.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> choose() => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const ExercisePicker());
  @override
  Widget build(BuildContext context) {
    final s = ref.watch(workspaceSessionProvider);
    if (s.memberId == null || s.tenantId == null) {
      return const SizedBox.shrink();
    }
    final gym = s.tenantId!,
        member = s.memberId!,
        repo = ref.watch(workoutRepoProvider);
    final plan =
        ref.watch(clientPlanProvider((gym: gym, member: member))).valueOrNull;
    return Scaffold(
        appBar: AppBar(title: const Text('My workout')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const FitnessPhoto(0, 'Strength training'),
          if (error != null) Text(error!),
          ref.watch(workoutsProvider).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => TextButton(
                  onPressed: () => ref.invalidate(workoutsProvider),
                  child: const Text('Reload workouts')),
              data: (sessions) {
                final current =
                    sessions.where((w) => w.finishedAt == null).firstOrNull;
                final sets =
                    ref.watch(trainingEntriesProvider).valueOrNull ?? [];
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (current == null) ...[
                        ListTile(
                            title: Text(plan?.name.isNotEmpty == true
                                ? plan!.name
                                : 'Choose your first exercise')),
                        FilledButton(
                            onPressed: busy
                                ? null
                                : () async {
                                    final exercises = plan?.exercises ?? [];
                                    final first = exercises.isEmpty
                                        ? await choose()
                                        : null;
                                    if (!mounted ||
                                        exercises.isEmpty && first == null) {
                                      return;
                                    }
                                    await act(() => repo.start(
                                        gym,
                                        member,
                                        plan?.name.isNotEmpty == true
                                            ? plan!.name
                                            : 'Personal workout',
                                        exercises.isEmpty
                                            ? [first!]
                                            : exercises));
                                  },
                            child: const Text('Start workout'))
                      ] else ...[
                        ListTile(
                            title: Text(current.name),
                            subtitle: const Text('Session in progress')),
                        for (final e in current.exercises.indexed)
                          Card(
                              child: Column(children: [
                            ListTile(
                                title: Text(e.$2),
                                subtitle: Text(
                                    '${sets.where((v) => v.workoutId == current.id && v.name == e.$2).length} sets logged')),
                            Wrap(children: [
                              TextButton(
                                  onPressed: () => showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      useSafeArea: true,
                                      builder: (_) => TrainingEntrySheet(
                                          JournalKind.set,
                                          exercise: e.$2,
                                          workoutId: current.id)),
                                  child: const Text('Log set')),
                              TextButton(
                                  onPressed: busy
                                      ? null
                                      : () async {
                                          final replacement = await choose();
                                          if (replacement != null && mounted) {
                                            await act(() => repo.swap(
                                                gym,
                                                member,
                                                current.id,
                                                e.$1,
                                                e.$2,
                                                replacement));
                                          }
                                        },
                                  child: const Text('Swap exercise'))
                            ])
                          ])),
                        OutlinedButton(
                            onPressed: () => context.push('/rest'),
                            child: const Text('Rest timer')),
                        FilledButton(
                            onPressed: busy
                                ? null
                                : () => act(
                                    () => repo.finish(gym, member, current.id)),
                            child: const Text('Finish workout'))
                      ],
                      const Divider(),
                      Text('Training history',
                          style: Theme.of(context).textTheme.titleLarge),
                      for (final w
                          in sessions.where((v) => v.finishedAt != null))
                        ExpansionTile(
                            title: Text(w.name),
                            subtitle: Text(
                                '${MaterialLocalizations.of(context).formatMediumDate(w.startedAt)} · ${w.finishedAt!.difference(w.startedAt).inMinutes} min'),
                            children: [
                              for (final e
                                  in sets.where((e) => e.workoutId == w.id))
                                ListTile(
                                    title: Text(e.name),
                                    trailing:
                                        Text('${e.amount} kg × ${e.reps}'))
                            ]),
                    ]);
              })
        ]));
  }
}

class ExercisePicker extends StatefulWidget {
  const ExercisePicker({super.key});
  @override
  State<ExercisePicker> createState() => _PickerState();
}

class _PickerState extends State<ExercisePicker> {
  String query = '';
  @override
  Widget build(BuildContext context) =>
      ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
        Text('Exercise library', style: Theme.of(context).textTheme.titleLarge),
        TextField(
            decoration: const InputDecoration(
                labelText: 'Search exercise or equipment'),
            onChanged: (v) => setState(() => query = v.trim().toLowerCase())),
        for (final m in movements.where((v) =>
            '${v.name} ${v.equipment} ${v.focus}'
                .toLowerCase()
                .contains(query)))
          ListTile(
              title: Text(m.name),
              subtitle: Text('${m.equipment} · ${m.focus}'),
              onTap: () => Navigator.pop(context, m.name)),
        if (query.isNotEmpty && query.length <= 96)
          TextButton(
              onPressed: () => Navigator.pop(context, query),
              child: const Text('Use custom exercise'))
      ]);
}
