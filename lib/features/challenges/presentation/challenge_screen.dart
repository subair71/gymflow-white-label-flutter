import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/workspace_session.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../domain/challenge_repository.dart';
import '../data/firebase_challenges.dart';

final challengeRepositoryProvider = Provider<ChallengeRepository>((ref) =>
    FirebaseChallenges(FirebaseFirestore.instance, FirebaseFunctions.instance));
final scoresProvider = StreamProvider.autoDispose
    .family<List<ChallengeScore>, ({String gym, String week})>((ref, k) =>
        ref.watch(challengeRepositoryProvider).scores(k.gym, k.week));
final ownChallenge = StreamProvider.autoDispose
    .family<ChallengeScore?, ({String gym, String member, String week})>((ref,
            k) =>
        ref.watch(challengeRepositoryProvider).own(k.gym, k.member, k.week));

class ChallengeScreen extends ConsumerStatefulWidget {
  const ChallengeScreen({super.key});
  @override
  ConsumerState<ChallengeScreen> createState() => _ChallengeState();
}

class _ChallengeState extends ConsumerState<ChallengeScreen> {
  final alias = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    alias.dispose();
    super.dispose();
  }

  Future<void> change(bool join) async {
    if (busy || join && alias.text.trim().isEmpty) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = ref.read(challengeRepositoryProvider);
      if (join) {
        await repo.join(alias.text.trim());
      } else {
        await repo.leave();
      }
    } catch (_) {
      if (mounted) setState(() => error = 'Could not update your entry.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(workspaceSessionProvider),
        g = s.tenantId,
        m = s.memberId,
        week = challengeWeek(DateTime.now());
    if (g == null || m == null) return const SizedBox.shrink();
    return Scaffold(
        appBar: AppBar(title: const Text('Gym challenge')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const FitnessPhoto(3, 'Weekly consistency club'),
          Text('Week of $week · UTC'),
          const Text(
              'Aim for three training days. Each day with a synced check-in after joining counts once.'),
          if (error != null) Text(error!),
          ref.watch(ownChallenge((gym: g, member: m, week: week))).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Your entry is unavailable.'),
              data: (entry) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (entry == null) ...[
                          TextField(
                              controller: alias,
                              maxLength: 32,
                              decoration: const InputDecoration(
                                  labelText: 'Public alias')),
                          const Text(
                              'Your alias and visit count will appear to members of this branch.'),
                          FilledButton(
                              onPressed: busy ? null : () => change(true),
                              child: const Text('Join this week'))
                        ] else ...[
                          Text('${entry.alias} · ${entry.days} / 3 days'),
                          LinearProgressIndicator(
                              value: (entry.days / 3).clamp(0, 1)),
                          TextButton(
                              onPressed: busy ? null : () => change(false),
                              child: const Text('Leave and remove my ranking'))
                        ]
                      ])),
          Text('Leaderboard', style: Theme.of(context).textTheme.titleLarge),
          ref.watch(scoresProvider((gym: g, week: week))).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Scores unavailable.'),
              data: (rows) => Column(children: [
                    if (rows.isEmpty)
                      const ListTile(title: Text('No scores yet.')),
                    for (final r in rows)
                      ListTile(
                          title: Text(r.alias),
                          trailing: Text('${r.days} days'))
                  ]))
        ]));
  }
}
