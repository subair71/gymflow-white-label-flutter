import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/router/workspace_session.dart';
import '../data/firestore_activity_repository.dart';
import '../domain/activity_repository.dart';

final activityRepositoryProvider = Provider<ActivityRepository>(
    (ref) => FirestoreActivityRepository(FirebaseFirestore.instance));
final gymActivity = StreamProvider.autoDispose
    .family<List<GymActivity>, String>(
        (ref, g) => ref.watch(activityRepositoryProvider).recent(g));
final activityFilter = StateProvider.autoDispose<String>((ref) => 'All');

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(workspaceSessionProvider).tenantId,
        filter = ref.watch(activityFilter);
    if (g == null) return const SizedBox.shrink();
    return Scaffold(
        appBar: AppBar(title: const Text('Activity log')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, children: [
            for (final v in [
              'All',
              'Team access',
              'Membership payment',
              'Retail sale',
              'Membership pause',
              'Facility'
            ])
              ChoiceChip(
                  label: Text(v),
                  selected: filter == v,
                  onSelected: (_) =>
                      ref.read(activityFilter.notifier).state = v)
          ]),
          ref.watch(gymActivity(g)).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Activity unavailable.'),
              data: (all) {
                final rows =
                    all.where((r) => filter == 'All' || r.category == filter);
                return Column(children: [
                  if (rows.isEmpty)
                    const ListTile(title: Text('No recorded activity')),
                  for (final r in rows)
                    ExpansionTile(
                        title: Text('${r.action} · ${r.category}'),
                        subtitle:
                            Text(DateFormat.yMMMd().add_jm().format(r.at)),
                        children: [
                          ListTile(
                              title: Text(r.actor), subtitle: Text(r.record)),
                          ListTile(
                              title: const Text('Changed fields'),
                              subtitle: Text(r.fields.join(', ')))
                        ])
                ]);
              })
        ]));
  }
}
