import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../config/tenant_brand_config.dart';
import '../widgets/fitness_layout.dart';
import '../../features/classes/presentation/class_providers.dart';
import '../../features/members/presentation/screens/members_directory_screen.dart';
import '../../features/operations/presentation/providers/operations_providers.dart';
import '../../features/training/presentation/training_providers.dart';

/// Composes feature projections for the wide pane. The shell has no feature dependencies.
class WorkspaceCompanion extends ConsumerWidget {
  final String path, role;
  const WorkspaceCompanion(this.path, this.role, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (path.startsWith('/members/') && path != '/members/new') {
      return const MembersDirectoryScreen();
    }
    final gym = ref.watch(tenantBrandProvider);
    final schedule = path == '/classes' || path == '/personal-training';
    final training = role == 'member' && !schedule;
    final desk = role == 'owner' || role == 'staff';
    final title = schedule
        ? 'Upcoming classes'
        : training
            ? 'My training week'
            : desk
                ? 'Entrance activity'
                : 'Coaching workspace';
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(gym.gymName.toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium),
      const SizedBox(height: 8),
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      FitnessPhoto(
          schedule
              ? 3
              : training
                  ? 0
                  : desk
                      ? 1
                      : 2,
          gym.branchName),
      const SizedBox(height: 12),
      if (schedule)
        ref.watch(timetableProvider).when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const Text('Classes unavailable.'),
            data: (items) {
              final next = items
                  .where((i) => i.startsAt.isAfter(DateTime.now()))
                  .take(4);
              return Column(children: [
                if (next.isEmpty)
                  const ListTile(title: Text('No upcoming classes')),
                for (final i in next)
                  ListTile(
                      title: Text(i.title),
                      subtitle: Text(
                          '${DateFormat.E().add_jm().format(i.startsAt)} · ${i.studio}'),
                      onTap: () => context.go('/classes'))
              ]);
            })
      else if (training)
        ref.watch(workoutsProvider).when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const Text('History unavailable.'),
            data: (rows) => Column(children: [
                  if (rows.isEmpty)
                    const ListTile(title: Text('Your first workout')),
                  for (final w in rows.take(3))
                    ListTile(
                        title: Text(w.name),
                        subtitle: Text(w.finishedAt == null
                            ? 'In progress'
                            : DateFormat.MMMd().format(w.startedAt)),
                        onTap: () => context.go('/workout'))
                ]))
      else if (desk)
        ref.watch(firestoreCheckInsStreamProvider).when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const Text('Attendance unavailable.'),
            data: (rows) => Column(children: [
                  if (rows.isEmpty)
                    const ListTile(title: Text('No recent check-ins')),
                  for (final r in rows.take(4))
                    ListTile(
                        title: Text(r.memberName),
                        subtitle: Text('${r.timeLabel} · ${r.planName}'),
                        onTap: () => context.go('/members/${r.memberId}'))
                ]))
      else
        ListTile(
            title: const Text('Assigned clients'),
            onTap: () => context.go('/coaching')),
      if (role == 'owner')
        ListTile(
            title: const Text('My branches'),
            leading: const Icon(Icons.storefront),
            onTap: () => context.push('/branches')),
      ListTile(
          title: const Text('Account'),
          leading: const Icon(Icons.person_outline),
          onTap: () => context.push('/account'))
    ]);
  }
}
