import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../training_providers.dart';

class WeeklyTraining extends ConsumerWidget {
  const WeeklyTraining({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final journal = ref.watch(trainingEntriesProvider),
        history = ref.watch(workoutsProvider);
    if (!journal.hasValue || !history.hasValue) return const SizedBox.shrink();
    final now = DateTime.now(),
        monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final complete = history.requireValue
        .where((w) => w.finishedAt != null && !w.finishedAt!.isBefore(monday))
        .length;
    final goal = journal.requireValue
        .where((e) => e.type == 'goal' && e.unit == 'sessions')
        .firstOrNull;
    final target = goal?.amount.ceil();
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Weekly training',
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(target == null
                      ? '$complete sessions completed'
                      : '$complete / $target sessions'),
                  if (target != null && target > 0)
                    LinearProgressIndicator(
                        value: (complete / target).clamp(0, 1)),
                ])));
  }
}
