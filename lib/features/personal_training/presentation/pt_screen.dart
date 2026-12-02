import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/router/workspace_session.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../domain/pt_repository.dart';
import 'pt_providers.dart';

class PtScreen extends ConsumerStatefulWidget {
  final String? member;
  const PtScreen({this.member, super.key});
  @override
  ConsumerState<PtScreen> createState() => _PtScreenState();
}

class _PtScreenState extends ConsumerState<PtScreen> {
  bool busy = false;
  String? feedback;
  Future<void> run(Future<void> Function() work) async {
    if (busy) return;
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      await work();
      if (mounted) setState(() => feedback = 'Saved.');
    } catch (_) {
      if (mounted) {
        setState(() => feedback =
            'Could not save. Check the slot, package balance and connection.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> addSlot(PtRepository repo) async {
    final now = DateTime.now();
    final day = await showDatePicker(
        context: context,
        firstDate: DateTime(now.year, now.month, now.day),
        initialDate: now,
        lastDate: now.add(const Duration(days: 365)));
    if (day == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (time == null || !mounted) return;
    final starts =
        DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (starts.millisecondsSinceEpoch % 1800000 != 0 ||
        !starts.isAfter(DateTime.now())) {
      setState(
          () => feedback = 'Select a future 30-minute slot on the half hour.');
      return;
    }
    await run(() => repo.publish(starts));
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(workspaceSessionProvider);
    final gym = session.tenantId;
    if (gym == null) return const SizedBox.shrink();
    final member = session.role == 'member' ? session.memberId : widget.member;
    final k = member == null ? null : (gym: gym, member: member);
    final repo = ref.watch(ptRepositoryProvider);
    final isDesk = ['owner', 'staff'].contains(session.role);
    final reservations = k == null ? null : ref.watch(ptBooked(k));
    return Scaffold(
        appBar: AppBar(title: const Text('Personal training')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const FitnessPhoto(2, 'Personal training'),
          if (k != null)
            ref.watch(ptBalance(k)).when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Package unavailable'),
                data: (p) => ListTile(
                    title: Text(p == null
                        ? 'No PT package'
                        : '${p.available} available · ${p.reserved} reserved'),
                    subtitle: p == null
                        ? null
                        : Text(
                            '${p.completed} completed · Valid until ${DateFormat.yMMMd().format(p.until)}'))),
          if (k != null && isDesk)
            OutlinedButton(
                onPressed: busy
                    ? null
                    : () => showDialog(
                        context: context,
                        builder: (_) =>
                            _PackageForm(member: k.member, repo: repo)),
                child: const Text('Issue a PT package')),
          if (session.role == 'trainer')
            FilledButton(
                onPressed: busy ? null : () => addSlot(repo),
                child: const Text('Publish a 30-minute slot')),
          if (feedback != null)
            Semantics(liveRegion: true, child: Text(feedback!)),
          ref.watch(ptTimetable(gym)).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => TextButton(
                  onPressed: () => ref.invalidate(ptTimetable(gym)),
                  child: const Text('Reload schedule')),
              data: (slots) {
                final now = DateTime.now();
                final visible = slots.where((s) => session.role == 'trainer'
                    ? s.coachId == session.uid
                    : s.start.isAfter(now));
                return Column(children: [
                  if (visible.isEmpty)
                    const ListTile(title: Text('No sessions scheduled')),
                  for (final s in visible)
                    Card(
                        child: ListTile(
                            title: Text(
                                DateFormat.MMMEd().add_jm().format(s.start)),
                            subtitle: Text([
                              s.coach,
                              s.status,
                              if (s.coachId == session.uid &&
                                  s.status != 'available')
                                ref
                                        .watch(
                                            ptAttendee((gym: gym, slot: s.id)))
                                        .valueOrNull ??
                                    ''
                            ].where((t) => t.isNotEmpty).join(' · ')),
                            trailing: session.role == 'member' &&
                                    reservations?.hasValue == true &&
                                    (s.status == 'available' ||
                                        reservations!.requireValue
                                            .contains(s.id))
                                ? TextButton(
                                    onPressed: busy
                                        ? null
                                        : () => run(() =>
                                            s.status == 'available'
                                                ? repo.reserve(s.id)
                                                : repo.cancel(s.id)),
                                    child: Text(s.status == 'available'
                                        ? 'Reserve'
                                        : 'Cancel'))
                                : s.coachId == session.uid &&
                                        s.status == 'reserved' &&
                                        !now.isBefore(s.start
                                            .add(const Duration(minutes: 30)))
                                    ? TextButton(
                                        onPressed: busy
                                            ? null
                                            : () =>
                                                run(() => repo.complete(s.id)),
                                        child: const Text('Complete'))
                                    : null))
                ]);
              })
        ]));
  }
}

class _PackageForm extends StatefulWidget {
  final String member;
  final PtRepository repo;
  const _PackageForm({required this.member, required this.repo});
  @override
  State<_PackageForm> createState() => _PackageFormState();
}

class _PackageFormState extends State<_PackageForm> {
  final count = TextEditingController(text: '4');
  final request = DateTime.now().microsecondsSinceEpoch.toString();
  DateTime until = DateTime.now().add(const Duration(days: 30));
  bool busy = false;
  String? error;
  @override
  void dispose() {
    count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Issue training credits'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: count,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Sessions (1–100)')),
            TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        final now = DateTime.now();
                        final day = await showDatePicker(
                            context: context,
                            initialDate: until,
                            firstDate: now,
                            lastDate: now.add(const Duration(days: 730)));
                        if (day != null && mounted) setState(() => until = day);
                      },
                child:
                    Text('Valid through ${DateFormat.yMMMd().format(until)}')),
            if (error != null) Text(error!)
          ]),
          actions: [
            TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final credits = int.tryParse(count.text);
                        if (credits == null || credits < 1 || credits > 100) {
                          setState(() => error = 'Enter 1–100 sessions.');
                          return;
                        }
                        setState(() => busy = true);
                        try {
                          await widget.repo.issue(
                              widget.member,
                              credits,
                              DateTime(until.year, until.month, until.day + 1),
                              request);
                          if (context.mounted) Navigator.pop(context);
                        } catch (_) {
                          if (mounted) {
                            setState(() {
                              busy = false;
                              error =
                                  'Could not issue credits. Check the current package and retry.';
                            });
                          }
                        }
                      },
                child: const Text('Issue credits'))
          ]);
}
