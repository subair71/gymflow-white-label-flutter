import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/router/workspace_session.dart';
import '../../../../core/widgets/fitness_layout.dart';
import '../../domain/repositories/floor_repository.dart';
import '../../data/repositories/firestore_floor_repository.dart';

final floorRepositoryProvider = Provider<FloorRepository>(
    (ref) => FirestoreFloorRepository(FirebaseFirestore.instance));
final onFloorProvider = StreamProvider.autoDispose<List<FloorVisit>>((ref) =>
    ref
        .watch(floorRepositoryProvider)
        .inside(ref.watch(workspaceSessionProvider).tenantId!));

class OccupancyScreen extends ConsumerWidget {
  const OccupancyScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
      appBar: AppBar(title: const Text('Live occupancy')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const FitnessPhoto(1, 'Main entrance'),
        ref.watch(onFloorProvider).when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => TextButton(
                onPressed: () => ref.invalidate(onFloorProvider),
                child: const Text('Retry floor count')),
            data: (rows) =>
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${rows.length} on the floor',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const Text(
                      'Updated from synced arrivals and recorded exits.'),
                  for (final v in rows)
                    ListTile(
                        title: Text(v.name),
                        subtitle: Text(TimeOfDay.fromDateTime(v.checkedInAt)
                            .format(context)),
                        trailing: TextButton(
                            onPressed: () async {
                              try {
                                await ref.read(floorRepositoryProvider).leave(
                                    ref
                                        .read(workspaceSessionProvider)
                                        .tenantId!,
                                    v);
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Exit could not be recorded. Refresh and retry.')));
                                }
                              }
                            },
                            child: const Text('Record exit')))
                ]))
      ]));
}
