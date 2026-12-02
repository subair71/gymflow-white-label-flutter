import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/workspace_session.dart';
import '../data/firebase_team_access.dart';
import '../domain/team_access.dart';

final teamRepositoryProvider = Provider<TeamAccessRepository>(
    (ref) => FirebaseTeamAccess(FirebaseFunctions.instance));
final branchEmployees = FutureProvider.autoDispose
    .family<List<TeamAccess>, String>(
        (ref, g) => ref.watch(teamRepositoryProvider).list(g));
const _descriptions = {
  'staff': 'Front desk · Members, check-in and payments',
  'trainer': 'Trainer · Coaching clients and class rosters',
  'suspended': 'Suspended · No operational access'
};

class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(workspaceSessionProvider).tenantId;
    if (g == null) return const SizedBox.shrink();
    return Scaffold(
        appBar: AppBar(title: const Text('Team permissions')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Branch · $g'),
          OutlinedButton(
              onPressed: () => context.push('/invite'),
              child: const Text('Invite a staff member or trainer')),
          ref.watch(branchEmployees(g)).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => TextButton(
                  onPressed: () => ref.invalidate(branchEmployees(g)),
                  child: const Text('Reload team')),
              data: (rows) => Column(children: [
                    if (rows.isEmpty)
                      const ListTile(title: Text('No staff or trainers yet.')),
                    for (final r in rows)
                      ListTile(
                          title: Text(r.name),
                          subtitle: Text(_descriptions[r.role] ?? r.role),
                          trailing: PopupMenuButton<String>(
                              tooltip: 'Change role',
                              itemBuilder: (_) => [
                                    for (final k in _descriptions.keys
                                        .where((v) => v != r.role))
                                      PopupMenuItem(value: k, child: Text(k))
                                  ],
                              onSelected: (newRole) async {
                                final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                            title: const Text(
                                                'Review branch access'),
                                            content: Text(
                                                '${r.name}\n${_descriptions[r.role]} → ${_descriptions[newRole]}\nBranch · $g'),
                                            actions: [
                                              TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(ctx, false),
                                                  child: const Text('Cancel')),
                                              FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(ctx, true),
                                                  child: const Text(
                                                      'Apply change'))
                                            ]));
                                if (!context.mounted || confirmed != true) {
                                  return;
                                }
                                try {
                                  await ref
                                      .read(teamRepositoryProvider)
                                      .change(g, r, newRole);
                                  if (context.mounted) {
                                    ref.invalidate(branchEmployees(g));
                                  }
                                } catch (_) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Access changed or is unavailable. Reload the team.')));
                                  }
                                }
                              }))
                  ]))
        ]));
  }
}
