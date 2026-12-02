import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/router/workspace_session.dart';
import '../domain/branch_repository.dart';
import '../data/firebase_branch_repository.dart';

final branchRepositoryProvider = Provider<BranchRepository>(
    (ref) => FirebaseBranchRepository(FirebaseFunctions.instance));
final ownedBranchesProvider = FutureProvider.autoDispose((ref) {
  final session = ref.watch(workspaceSessionProvider);
  if (session.role != 'owner') return Future.value(<GymBranch>[]);
  return ref.watch(branchRepositoryProvider).owned();
});

class BranchesScreen extends ConsumerStatefulWidget {
  const BranchesScreen({super.key});
  @override
  ConsumerState<BranchesScreen> createState() => _BranchesState();
}

class _BranchesState extends ConsumerState<BranchesScreen> {
  final name = TextEditingController(), id = TextEditingController();
  String? error, requestId;
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    id.dispose();
    super.dispose();
  }

  Future<void> act(Future<void> Function() fn) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await fn();
      if (mounted) {
        ref.invalidate(ownedBranchesProvider);
        setState(() {
          name.clear();
          id.clear();
          requestId = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error =
            'Could not update this branch. Check the branch code and connection.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(workspaceSessionProvider).tenantId,
        repo = ref.watch(branchRepositoryProvider);
    return Scaffold(
        appBar: AppBar(
            title: const Text('My branches'),
            leading: BackButton(onPressed: () => context.go('/account'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text(
              'Each branch has its own subscription, members and staff.'),
          if (error != null) Semantics(liveRegion: true, child: Text(error!)),
          ref.watch(ownedBranchesProvider).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => TextButton(
                  onPressed: () => ref.invalidate(ownedBranchesProvider),
                  child: const Text('Reload branches')),
              data: (rows) => Column(children: [
                    for (final b in rows)
                      Card(
                          child: ListTile(
                              title: Text(b.name),
                              subtitle: Text(b.until.isAfter(DateTime.now())
                                  ? '${b.status} · until ${DateFormat.yMMMd().format(b.until)}'
                                  : 'Subscription required'),
                              trailing: b.id == current
                                  ? const Icon(Icons.check_circle)
                                  : null,
                              onTap: busy
                                  ? null
                                  : () => b.id == current
                                      ? context.go('/overview')
                                      : act(() => repo.select(b.id)))),
                  ])),
          TextButton(
              onPressed: busy ? null : () => context.go('/subscribe'),
              child: const Text('Manage selected branch subscription')),
          ExpansionTile(title: const Text('Add branch'), children: [
            TextField(
                controller: name,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Branch name')),
            TextField(
                controller: id,
                maxLength: 90,
                decoration:
                    const InputDecoration(labelText: 'Unique branch code')),
            const Text('The new branch opens when its subscription activates.'),
            FilledButton(
                onPressed: busy
                    ? null
                    : () {
                        final code = id.text.trim(), branch = name.text.trim();
                        if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(code) ||
                            branch.isEmpty) {
                          setState(() => error =
                              'Enter a name and a lowercase branch code.');
                          return;
                        }
                        requestId ??=
                            DateTime.now().microsecondsSinceEpoch.toString();
                        act(() => repo.create(code, branch, requestId!));
                      },
                child: const Text('Create branch'))
          ])
        ]));
  }
}
