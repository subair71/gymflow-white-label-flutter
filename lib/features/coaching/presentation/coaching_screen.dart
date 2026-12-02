import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/workspace_session.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../domain/coaching_repository.dart';

import 'coaching_providers.dart';
import 'assessment_panel.dart';

class CoachingScreen extends ConsumerWidget {
  final String? member;
  const CoachingScreen({this.member, super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(workspaceSessionProvider);
    final id = s.role == 'member' ? s.memberId : member;
    if (s.tenantId == null) return const SizedBox.shrink();
    return Scaffold(
        appBar: AppBar(
            title: Text(id == null ? 'Coach workspace' : 'Coaching program')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const FitnessPhoto(2, 'Personal training'),
          if (id == null) ...[
            ListTile(
                title: const Text('My trainer ID'),
                subtitle: SelectableText(s.uid ?? ''),
                trailing: IconButton(
                    tooltip: 'Copy trainer ID',
                    icon: const Icon(Icons.copy),
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: s.uid!)))),
            ref.watch(assignedClientsProvider).when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Unable to load assignments.'),
                data: (rows) => Column(children: [
                      if (rows.isEmpty)
                        const Text(
                            'Your owner can assign a member using your trainer ID.'),
                      for (final c in rows)
                        ListTile(
                            title: Text(c.name.isEmpty
                                ? 'Program awaiting setup'
                                : c.name),
                            subtitle: Text(c.memberId),
                            onTap: () =>
                                context.push('/coaching/${c.memberId}'))
                    ]))
          ] else
            _ClientProgram(
                key: ValueKey((s.tenantId, id)),
                client: (gym: s.tenantId!, member: id),
                role: s.role!,
                uid: s.uid!)
        ]));
  }
}

class _ClientProgram extends ConsumerStatefulWidget {
  final ClientRef client;
  final String role, uid;
  const _ClientProgram(
      {super.key, required this.client, required this.role, required this.uid});
  @override
  ConsumerState<_ClientProgram> createState() => _ClientProgramState();
}

class _ClientProgramState extends ConsumerState<_ClientProgram> {
  final message = TextEditingController();
  bool sending = false;
  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> compose(ClientPlan? plan, bool assign) async {
    final result = await showDialog<(String, String)?>(
        context: context,
        builder: (_) => _PlanEditor(plan: plan, assign: assign));
    if (result == null || !mounted) return;
    try {
      final repo = ref.read(coachingRepoProvider);
      final c = widget.client;
      if (assign) {
        await repo.assign(c.gym, c.member, result.$1);
      } else {
        await repo.publish(
            c.gym,
            c.member,
            result.$1,
            result.$2
                .split('\n')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList());
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Unable to save. Check the assignment and try again.')));
      }
    }
  }

  Future<void> send() async {
    final text = message.text.trim();
    if (text.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      final c = widget.client;
      await ref
          .read(coachingRepoProvider)
          .send(c.gym, c.member, widget.uid, text);
      if (mounted) message.clear();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not send the message.')));
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      ref.watch(clientPlanProvider(widget.client)).when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const ListTile(title: Text('Program unavailable')),
          data: (p) =>
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 14),
                Text(
                    p?.name.isNotEmpty == true
                        ? p!.name
                        : 'No published program',
                    style: Theme.of(context).textTheme.titleLarge),
                if (p != null)
                  for (final e in p.exercises)
                    ListTile(
                        leading: const Icon(Icons.fitness_center),
                        title: Text(e)),
                if (widget.role == 'trainer' && p != null)
                  ExpansionTile(
                      title: const Text('Shared training journal'),
                      children: [
                        ref.watch(sharedClientJournal(widget.client)).when(
                            loading: () => const LinearProgressIndicator(),
                            error: (_, __) =>
                                const Text('Journal unavailable.'),
                            data: (rows) => Column(children: [
                                  if (rows.isEmpty)
                                    const ListTile(
                                        title: Text('No entries shared.')),
                                  for (final e in rows)
                                    ListTile(
                                        title: Text(e.name),
                                        subtitle: Text(
                                            '${e.amount} ${e.unit} · ${MaterialLocalizations.of(context).formatMediumDate(e.recordedAt)}'))
                                ]))
                      ]),
                if (widget.role == 'owner')
                  OutlinedButton(
                      onPressed: () => compose(p, true),
                      child: Text(
                          p == null ? 'Assign trainer' : 'Change trainer')),
                if (p != null &&
                    (widget.role == 'trainer' || widget.role == 'owner'))
                  FilledButton(
                      onPressed: () => compose(p, false),
                      child: const Text('Edit training program')),
                if (p != null && widget.role != 'owner')
                  AssessmentPanel(widget.client,
                      coach: widget.role == 'trainer' ? widget.uid : null),
                if (p != null && widget.role == 'member')
                  FilledButton(
                      onPressed: () => context.push('/training'),
                      child: const Text('Open training journal')),
                if (p != null && widget.role != 'owner') ...[
                  const Divider(),
                  Text('Coach inbox',
                      style: Theme.of(context).textTheme.titleLarge),
                  TextField(
                      controller: message,
                      maxLength: 1000,
                      decoration: const InputDecoration(labelText: 'Message')),
                  FilledButton(
                      onPressed: sending ? null : send,
                      child: const Text('Send')),
                  ref.watch(clientMessagesProvider(widget.client)).when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => const Text('Unable to load messages.'),
                      data: (rows) => Column(children: [
                            for (final m in rows)
                              ListTile(
                                  title: Text(m.text),
                                  subtitle: Text(m.sender == widget.uid
                                      ? 'You'
                                      : widget.role == 'member'
                                          ? 'Coach'
                                          : 'Member'))
                          ]))
                ]
              ]));
}

class _PlanEditor extends StatefulWidget {
  final ClientPlan? plan;
  final bool assign;
  const _PlanEditor({this.plan, required this.assign});
  @override
  State<_PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends State<_PlanEditor> {
  late final TextEditingController title, exercises;
  String? validation;
  @override
  void initState() {
    super.initState();
    title = TextEditingController(
        text: widget.assign ? widget.plan?.coachUid : widget.plan?.name);
    exercises = TextEditingController(text: widget.plan?.exercises.join('\n'));
  }

  @override
  void dispose() {
    title.dispose();
    exercises.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: Text(widget.assign ? 'Assign coach' : 'Program builder'),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: title,
                maxLength: 128,
                decoration: InputDecoration(
                    labelText: widget.assign ? 'Trainer ID' : 'Program name')),
            if (!widget.assign)
              TextField(
                  controller: exercises,
                  maxLines: 5,
                  maxLength: 3000,
                  decoration: const InputDecoration(
                      labelText: 'One exercise per line',
                      hintText: 'Cable row · 3 × 10 · 60 sec rest')),
            if (validation != null) Text(validation!)
          ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () {
                  if (title.text.trim().isEmpty ||
                      !widget.assign && exercises.text.trim().isEmpty) {
                    return;
                  }
                  final lines = exercises.text
                      .split('\n')
                      .map((v) => v.trim())
                      .where((v) => v.isNotEmpty);
                  if (!widget.assign &&
                      (lines.length > 100 || lines.any((v) => v.length > 96))) {
                    setState(() => validation =
                        'Use up to 100 exercises and 96 characters per line.');
                    return;
                  }
                  Navigator.pop(
                      context, (title.text.trim(), exercises.text.trim()));
                },
                child: const Text('Save'))
          ]);
}
