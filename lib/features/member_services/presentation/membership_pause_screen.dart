import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:intl/intl.dart';
import '../../../core/router/workspace_session.dart';
import '../data/firebase_pause_repository.dart';
import '../domain/membership_pause.dart';

final pauseRepositoryProvider = Provider<PauseRepository>((ref) =>
    FirebasePauseRepository(
        FirebaseFirestore.instance, FirebaseFunctions.instance,ref.watch(workspaceSessionProvider.select((s)=>s.tenantId))));
final pauseHistory = StreamProvider.autoDispose
    .family<List<MembershipPause>, ({String gym, String member})>((ref, k) =>
        ref.watch(pauseRepositoryProvider).history(k.gym, k.member));

class MembershipPauseScreen extends ConsumerStatefulWidget {
  final String member;
  const MembershipPauseScreen(this.member, {super.key});
  @override
  ConsumerState<MembershipPauseScreen> createState() => _PauseState();
}

class _PauseState extends ConsumerState<MembershipPauseScreen> {
  DateTimeRange? period;
  bool extend = true, busy = false;
  String? id, feedback;
  @override
  Widget build(BuildContext context) {
    final s = ref.watch(workspaceSessionProvider);
    final gym = s.tenantId,
        member = s.role == 'member' ? s.memberId : widget.member;
    if (gym == null || member == null) return const SizedBox.shrink();
    final range = period;
    return Scaffold(
        appBar: AppBar(title: const Text('Membership pause')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (s.role != 'member') ...[
            Text('Choose the first day off and the day access resumes.',
                style: Theme.of(context).textTheme.titleMedium),
            OutlinedButton(
                onPressed: busy
                    ? null
                    : () async {
                        final now = DateTime.now();
                        final r = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(now.year, now.month, now.day),
                            lastDate: DateTime(now.year + 2),
                            initialDateRange: period);
                        if (r != null && mounted) {
                          setState(() {
                            period = r;
                            id = null;
                          });
                        }
                      },
                child: Text(range == null
                    ? 'Choose pause and resume dates'
                    : '${DateFormat.yMMMd().format(range.start)} → ${DateFormat.yMMMd().format(range.end)}')),
            SwitchListTile(
                title: const Text(
                    'Extend membership expiry by the pause duration'),
                value: extend,
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                          extend = v;
                          id = null;
                        })),
            if (range != null)
              Text(
                  'Access resumes on ${DateFormat.yMMMd().format(range.end)}.'),
            FilledButton(
                onPressed:
                    busy || range == null || !range.end.isAfter(range.start)
                        ? null
                        : () async {
                            final repo = ref.read(pauseRepositoryProvider);
                            id ??= repo.nextId();
                            setState(() => busy = true);
                            try {
                              await repo.schedule(
                                  member, id!, range.start, range.end, extend);
                              if (mounted) {
                                setState(() {
                                  feedback = 'Pause scheduled.';
                                  period = null;
                                  id = null;
                                });
                              }
                            } catch (_) {
                              if (mounted) {
                                setState(() => feedback =
                                    'Could not schedule this pause. Check the membership and any existing pause.');
                              }
                            } finally {
                              if (mounted) setState(() => busy = false);
                            }
                          },
                child: const Text('Confirm pause')),
            if (feedback != null)
              Semantics(liveRegion: true, child: Text(feedback!))
          ],
          const SizedBox(height: 16),
          Text('Pause history', style: Theme.of(context).textTheme.titleMedium),
          ref.watch(pauseHistory((gym: gym, member: member))).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Pause history unavailable.'),
              data: (rows) => Column(children: [
                    if (rows.isEmpty)
                      const ListTile(title: Text('No pauses recorded.')),
                    for (final r in rows)
                      ListTile(
                          title: Text(
                              '${DateFormat.yMMMd().format(r.start)} – ${DateFormat.yMMMd().format(r.end)}'),
                          subtitle: Text(r.extendExpiry
                              ? 'Expiry extended'
                              : 'Original expiry retained'))
                  ]))
        ]));
  }
}
