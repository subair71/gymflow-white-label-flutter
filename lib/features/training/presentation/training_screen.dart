import 'widgets/progress_panel.dart';
import 'widgets/weekly_training.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/workspace_session.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../domain/training_journal.dart';
import 'training_providers.dart';

enum JournalKind {
  set('Working set', 'Exercise', 'kg'),
  measurement('Measurement', 'Measurement', 'cm'),
  habit('Daily habit', 'Habit', 'times'),
  goal('Weekly goal', 'Goal', 'sessions');

  const JournalKind(this.title, this.field, this.unit);
  final String title, field, unit;
}

class TrainingScreen extends ConsumerWidget {
  const TrainingScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(trainingEntriesProvider);
    final journal = entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => TextButton(
            onPressed: () => ref.invalidate(trainingEntriesProvider),
            child: const Text('Retry journal')),
        data: (items) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (items.isEmpty)
                const ListTile(
                    title: Text('Your journal is ready'),
                    subtitle:
                        Text('Log a set or add your first training goal.')),
              for (final e in items)
                ListTile(
                    onLongPress: () async {
                      final choice = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                                  title: Text(e.shared
                                      ? 'Stop sharing this entry?'
                                      : 'Share this entry with your coach?'),
                                  content: Text(e.name),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(c, false),
                                        child: const Text('Cancel')),
                                    FilledButton(
                                        onPressed: () => Navigator.pop(c, true),
                                        child: Text(e.shared
                                            ? 'Stop sharing'
                                            : 'Share'))
                                  ]));
                      if (choice == true && context.mounted) {
                        final s = ref.read(workspaceSessionProvider);
                        if (s.tenantId == null || s.memberId == null) return;
                        try {
                          await ref
                              .read(trainingJournalProvider)
                              .share(s.tenantId!, s.memberId!, e.id, !e.shared);
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Sharing preference could not be saved.')));
                          }
                        }
                      }
                    },
                    leading: Icon(e.type == 'set'
                        ? Icons.fitness_center
                        : Icons.timeline),
                    title: Text(e.name),
                    subtitle: Text(
                        '${MaterialLocalizations.of(context).formatMediumDate(e.recordedAt)} · ${e.type} · ${e.shared ? 'Shared' : 'Private'}'),
                    trailing: Text(
                        '${e.amount.toStringAsFixed(e.amount % 1 == 0 ? 0 : 1)} ${e.unit}${e.reps > 0 ? ' × ${e.reps}' : ''}')),
            ]));
    return Scaffold(
        appBar: AppBar(title: const Text('Training journal'), actions: [
          IconButton(
              tooltip: 'Account',
              onPressed: () => context.push('/account'),
              icon: const Icon(Icons.account_circle_outlined))
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const WorkoutHero('Today on the training floor'),
          const WeeklyTraining(),
          ListTile(
              title: const Text('Weekly gym challenge'),
              leading: const Icon(Icons.emoji_events_outlined),
              onTap: () => context.push('/challenge')),
          FilledButton(
              onPressed: () => context.push('/workout'),
              child: const Text('Open my workout')),
          ListTile(
              title: const Text('My coaching program'),
              onTap: () => context.push('/coaching')),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final k in JournalKind.values)
              ActionChip(
                  label: Text(k.title),
                  onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => TrainingEntrySheet(k)))
          ]),
          ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Rest timer'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/rest')),
          if (entries.hasValue) ProgressPanel(entries.requireValue),
          const Text('Long-press a journal entry to change coach sharing.'),
          Text('My history', style: Theme.of(context).textTheme.titleLarge),
          journal
        ]));
  }
}

class TrainingEntrySheet extends ConsumerStatefulWidget {
  final JournalKind kind;
  final String? exercise, workoutId;
  const TrainingEntrySheet(this.kind,
      {this.exercise, this.workoutId, super.key});
  @override
  ConsumerState<TrainingEntrySheet> createState() => _EntryState();
}

class _EntryState extends ConsumerState<TrainingEntrySheet> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      amount = TextEditingController(),
      reps = TextEditingController(text: '10');
  bool busy = false, share = false;
  String? failure;
  late final String id;
  @override
  void initState() {
    super.initState();
    name.text = widget.exercise ?? '';
    id = ref.read(trainingJournalProvider).nextId();
  }

  @override
  void dispose() {
    name.dispose();
    amount.dispose();
    reps.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final session = ref.read(workspaceSessionProvider);
    if (!session.active ||
        session.role != 'member' ||
        session.memberId == null) {
      return;
    }
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      await ref.read(trainingJournalProvider).save(
          session.tenantId!,
          session.memberId!,
          TrainingEntry(
              id: id,
              shared: share,
              workoutId: widget.workoutId,
              type: widget.kind.name,
              name: name.text.trim(),
              amount: double.parse(amount.text),
              unit: widget.kind.unit,
              reps: widget.kind == JournalKind.set ? int.parse(reps.text) : 0,
              recordedAt: DateTime.now()));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          failure = 'Could not save this entry. Retry when connected.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
      padding: EdgeInsets.fromLTRB(
          20, 18, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Form(
          key: form,
          child: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Text(widget.kind.title,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                    controller: name,
                    maxLength: 96,
                    decoration: InputDecoration(labelText: widget.kind.field),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Enter a name' : null),
                TextFormField(
                    controller: amount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                        labelText: 'Amount (${widget.kind.unit})'),
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      return n == null || !n.isFinite || n <= 0 || n > 100000
                          ? 'Enter a positive amount up to 100,000'
                          : null;
                    }),
                if (widget.kind == JournalKind.set)
                  TextFormField(
                      controller: reps,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Repetitions'),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return n == null || n < 1 || n > 1000
                            ? 'Enter 1–1,000 reps'
                            : null;
                      }),
                SwitchListTile(
                    title:
                        const Text('Share this entry with my assigned coach'),
                    value: share,
                    onChanged: busy ? null : (v) => setState(() => share = v)),
                if (failure != null) Text(failure!),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: busy ? null : save,
                    child: Text(busy ? 'Saving…' : 'Save entry'))
              ]))));
}

class RestTimerScreen extends StatefulWidget {
  const RestTimerScreen({super.key});
  @override
  State<RestTimerScreen> createState() => _RestState();
}

class _RestState extends State<RestTimerScreen> {
  final clock = RestClock(const Duration(seconds: 60));
  final ticks = ValueNotifier<int>(60);
  Timer? timer;
  @override
  void initState() {
    super.initState();
    clock.start();
    timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      ticks.value = (clock.remaining.inMilliseconds / 1000).ceil();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    clock.pause();
    ticks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Rest timer')),
      body: Center(
          child: ValueListenableBuilder<int>(
              valueListenable: ticks,
              builder: (context, s, _) =>
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    Semantics(
                        label: '$s seconds remaining',
                        child: Stack(alignment: Alignment.center, children: [
                          if (!MediaQuery.disableAnimationsOf(context))
                            SizedBox.square(
                                dimension: 170,
                                child: CircularProgressIndicator(
                                    value: s / clock.target.inSeconds,
                                    strokeWidth: 8)),
                          Text(
                              '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}',
                              style: Theme.of(context).textTheme.displaySmall)
                        ])),
                    const SizedBox(height: 24),
                    Text(s == 0 ? 'Ready for your next set' : 'Rest remaining'),
                    Wrap(spacing: 8, children: [
                      TextButton(
                          onPressed: () => setState(clock.extend),
                          child: const Text('+15 sec')),
                      TextButton(
                          onPressed: () => setState(
                              clock.running ? clock.pause : clock.start),
                          child: Text(clock.running ? 'Pause' : 'Resume')),
                      TextButton(
                          onPressed: () => context.pop(),
                          child: const Text('Finish'))
                    ])
                  ]))));
}
