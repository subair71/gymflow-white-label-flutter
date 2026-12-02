import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/router/workspace_session.dart';
import '../domain/desk_repository.dart';
import 'desk_providers.dart';

const stages = {
  'newLead': 'New enquiry',
  'trial': 'Trial visit',
  'followUp': 'Follow-up',
  'converted': 'Converted'
};

class DeskScreen extends ConsumerStatefulWidget {
  final bool guests;
  const DeskScreen({super.key, this.guests = false});
  @override
  ConsumerState<DeskScreen> createState() => _DeskState();
}

class _DeskState extends ConsumerState<DeskScreen> {
  final field = TextEditingController();
  bool consent = false, busy = false;
  String? message;
  String filter = 'All';
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  Future<void> work(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await task();
      if (mounted) {
        setState(() {
          field.clear();
          consent = false;
          message = 'Saved.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
            () => message = 'Could not save. Check the details and try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(workspaceSessionProvider),
        repo = ref.watch(deskRepositoryProvider);
    final gym = s.tenantId, uid = s.uid;
    if (gym == null || uid == null) return const SizedBox.shrink();
    final self = s.role == 'member';
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return Scaffold(
        appBar: AppBar(
            title: Text(widget.guests ? 'Guest passes' : 'Trial follow-ups')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (message != null)
            Semantics(liveRegion: true, child: Text(message!)),
          if (widget.guests) ...[
            TextField(
                controller: field,
                maxLength: self ? 96 : 32,
                decoration: InputDecoration(
                    labelText: self ? 'Guest name' : 'Guest pass code')),
            if (!self)
              CheckboxListTile(
                  value: consent,
                  onChanged: (v) => setState(() => consent = v ?? false),
                  title: const Text('Guest agreed to a trial follow-up')),
            FilledButton(
                onPressed: busy
                    ? null
                    : () {
                        final v = field.text.trim();
                        if (v.isEmpty) return;
                        if (self && s.memberId != null) {
                          work(() => repo.invite(gym, s.memberId!, v));
                        } else if (!self &&
                            RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(v)) {
                          work(() => repo.redeem(gym, v, uid, consent));
                        }
                      },
                child:
                    Text(self ? 'Issue one-visit pass' : 'Redeem one visit')),
            if (self && s.memberId != null)
              ref.watch(guestPasses((gym: gym, member: s.memberId!))).when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => const Text('Passes unavailable.'),
                  data: (passes) => Column(children: [
                        for (final p in passes)
                          ListTile(
                              title: Text(p.name),
                              subtitle: Text(p.used
                                  ? 'Redeemed'
                                  : now.isAfter(p.expiry)
                                      ? 'Expired'
                                      : 'Valid until ${DateFormat.yMMMd().format(p.expiry)}'),
                              trailing: !p.used && p.expiry.isAfter(now)
                                  ? IconButton(
                                      tooltip: 'Copy guest pass code',
                                      onPressed: () => Clipboard.setData(
                                          ClipboardData(text: p.code)),
                                      icon: const Icon(Icons.copy))
                                  : null)
                      ]))
          ] else ...[
            FilledButton.icon(
                onPressed: () => showDialog(
                    context: context,
                    builder: (_) =>
                        _LeadForm(gym: gym, owner: uid, repo: repo)),
                icon: const Icon(Icons.add),
                label: const Text('Add enquiry')),
            Wrap(spacing: 8, children: [
              for (final v in ['All', 'Due', 'Upcoming', 'Closed'])
                ChoiceChip(
                    label: Text(v),
                    selected: v == filter,
                    onSelected: (_) => setState(() => filter = v))
            ]),
            ref.watch(deskLeads(gym)).when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Enquiries unavailable.'),
                data: (rows) {
                  final shown = rows.where((r) =>
                      filter == 'All' ||
                      (filter == 'Closed'
                          ? r.stage == 'converted'
                          : r.stage != 'converted' &&
                              (filter == 'Due'
                                  ? (r.followUp?.isBefore(tomorrow) ?? true)
                                  : !(r.followUp?.isBefore(tomorrow) ??
                                      true))));
                  return Column(children: [
                    if (shown.isEmpty)
                      const ListTile(title: Text('No matching enquiries')),
                    for (final r in shown)
                      ListTile(
                          title: Text(r.name),
                          subtitle: Text([
                            stages[r.stage] ?? r.stage,
                            r.interest,
                            if (r.followUp != null)
                              DateFormat.MMMd().add_jm().format(r.followUp!),
                            if (r.owner == uid) 'Assigned to you'
                          ].where((v) => v.isNotEmpty).join(' · ')),
                          onTap: () => showDialog(
                              context: context,
                              builder: (_) => _LeadForm(
                                  gym: gym, owner: uid, repo: repo, lead: r)))
                  ]);
                })
          ]
        ]));
  }
}

class _LeadForm extends StatefulWidget {
  final String gym, owner;
  final DeskRepository repo;
  final TrialLead? lead;
  const _LeadForm(
      {required this.gym, required this.owner, required this.repo, this.lead});
  @override
  State<_LeadForm> createState() => _LeadFormState();
}

class _LeadFormState extends State<_LeadForm> {
  final name = TextEditingController(), interest = TextEditingController();
  late DateTime next;
  late String stage;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    name.text = widget.lead?.name ?? '';
    interest.text = widget.lead?.interest ?? '';
    stage = widget.lead?.stage ?? 'newLead';
    next = widget.lead?.followUp ?? DateTime.now().add(const Duration(days: 1));
  }

  @override
  void dispose() {
    name.dispose();
    interest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: Text(widget.lead?.name ?? 'New enquiry'),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (widget.lead == null) ...[
              TextField(
                  controller: name,
                  maxLength: 96,
                  decoration: const InputDecoration(labelText: 'Name')),
              TextField(
                  controller: interest,
                  maxLength: 180,
                  decoration: const InputDecoration(labelText: 'Interested in'))
            ] else
              DropdownButton<String>(
                  value: stages.containsKey(stage) ? stage : null,
                  isExpanded: true,
                  items: [
                    for (final e in stages.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value))
                  ],
                  onChanged: (v) => setState(() => stage = v ?? stage)),
            TextButton(
                onPressed: () async {
                  final now = DateTime.now();
                  final d = await showDatePicker(
                      context: context,
                      initialDate: next.isBefore(now) ? now : next,
                      firstDate: DateTime(now.year, now.month, now.day),
                      lastDate: DateTime(now.year + 5));
                  if (!context.mounted || d == null) return;
                  final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(next));
                  if (t != null && mounted) {
                    setState(() => next =
                        DateTime(d.year, d.month, d.day, t.hour, t.minute));
                  }
                },
                child: Text(
                    'Follow up · ${DateFormat.MMMd().add_jm().format(next)}')),
            if (error != null) Text(error!)
          ])),
          actions: [
            TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (name.text.trim().isEmpty) return;
                        setState(() => busy = true);
                        try {
                          final old = widget.lead;
                          if (old == null) {
                            await widget.repo.record(
                                widget.gym,
                                name.text.trim(),
                                interest.text.trim(),
                                widget.owner,
                                next);
                          } else {
                            await widget.repo.progress(
                                widget.gym, old, stage, widget.owner, next);
                          }
                          if (context.mounted) Navigator.pop(context);
                        } catch (_) {
                          if (mounted) {
                            setState(() {
                              busy = false;
                              error = 'Could not save this enquiry.';
                            });
                          }
                        }
                      },
                child: const Text('Assign to me and save'))
          ]);
}
