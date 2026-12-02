import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../../core/router/workspace_session.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../domain/class_repository.dart';

import 'class_providers.dart';

String _when(BuildContext context, DateTime date) {
  final l = MaterialLocalizations.of(context);
  return '${l.formatMediumDate(date)} · ${l.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
}

class ClassSchedule extends ConsumerWidget {
  const ClassSchedule({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(workspaceSessionProvider).role;
    final day = ref.watch(timetableDayProvider), now = DateTime.now();
    final selectedDay =
        day == null ? null : DateTime(now.year, now.month, now.day + day);
    return Scaffold(
        appBar: AppBar(title: const Text('Class timetable'), actions: [
          if (['owner', 'staff'].contains(role))
            IconButton(
                tooltip: 'Schedule a class',
                icon: const Icon(Icons.add),
                onPressed: () => showDialog(
                    context: context, builder: (_) => const _NewClass()))
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const FitnessPhoto(3, 'Group training'),
          OutlinedButton.icon(
              onPressed: () => context.push('/personal-training'),
              icon: const Icon(Icons.sports),
              label: const Text('Personal training appointments')),
          Wrap(spacing: 8, children: [
            for (final option in <int?>[null, 0, 1, 2])
              ChoiceChip(
                  label: Text(option == null
                      ? 'All'
                      : option == 0
                          ? 'Today'
                          : option == 1
                              ? 'Tomorrow'
                              : MaterialLocalizations.of(context)
                                  .formatShortDate(DateTime(
                                      now.year, now.month, now.day + 2))),
                  selected: day == option,
                  onSelected: (_) =>
                      ref.read(timetableDayProvider.notifier).state = option)
          ]),
          const SizedBox(height: 14),
          ref.watch(timetableProvider).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => TextButton(
                  onPressed: () => ref.invalidate(timetableProvider),
                  child: const Text('Retry timetable')),
              data: (rows) {
                final items = rows.where((i) =>
                    selectedDay == null ||
                    DateUtils.isSameDay(selectedDay, i.startsAt));
                return Column(children: [
                  if (items.isEmpty)
                    const ListTile(title: Text('No classes scheduled')),
                  for (final item in items)
                    _ClassCard(key: ValueKey(item.id), item: item)
                ]);
              })
        ]));
  }
}

class _ClassCard extends ConsumerStatefulWidget {
  final GymClass item;
  const _ClassCard({super.key, required this.item});
  @override
  ConsumerState<_ClassCard> createState() => _ClassState();
}

class _ClassState extends ConsumerState<_ClassCard> {
  bool busy = false;
  Future<void> change(String action, {String? member}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await ref
          .read(classRepositoryProvider)
          .change(widget.item.id, action, member: member);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e is FirebaseFunctionsException
                ? e.message ?? 'Could not update booking'
                : 'Could not update booking. Try again.')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.item;
    final s = ref.watch(workspaceSessionProvider);
    if (s.tenantId == null) return const SizedBox.shrink();
    return Card(
        child: ExpansionTile(
            title: Text(i.title),
            subtitle: Text(
                '${_when(context, i.startsAt)}\n${i.studio} · ${i.coach} · ${i.booked}/${i.capacity} places'),
            children: [
          if (s.role == 'member' && s.memberId != null)
            ref
                .watch(seatProvider(
                    (gym: s.tenantId!, id: i.id, member: s.memberId!)))
                .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => const Text('Booking unavailable'),
                    data: (seat) => ListTile(
                        title: Text(seat?.status == 'offered'
                            ? 'Seat available · 10-minute offer'
                            : seat?.status ?? 'No booking'),
                        trailing: TextButton(
                            onPressed:
                                busy || !i.startsAt.isAfter(DateTime.now())
                                    ? null
                                    : () => change(seat == null
                                        ? 'join'
                                        : seat.status == 'offered'
                                            ? 'accept'
                                            : 'cancel'),
                            child: Text(seat?.status == 'offered'
                                ? 'Accept seat'
                                : seat != null
                                    ? 'Cancel booking'
                                    : i.booked >= i.capacity
                                        ? 'Join waitlist'
                                        : 'Book class'))))
          else
            ref.watch(rosterProvider((gym: s.tenantId!, id: i.id))).when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Roster unavailable'),
                data: (rows) => Column(children: [
                      if (rows.isEmpty)
                        const ListTile(title: Text('No reservations yet')),
                      for (final r in rows)
                        ListTile(
                            title: Text(r.name),
                            subtitle: Text(r.status),
                            trailing: r.status == 'booked'
                                ? TextButton(
                                    onPressed: busy
                                        ? null
                                        : () => change('arrive', member: r.id),
                                    child: const Text('Check in'))
                                : null)
                    ]))
        ]));
  }
}

class _NewClass extends ConsumerStatefulWidget {
  const _NewClass();
  @override
  ConsumerState<_NewClass> createState() => _NewClassState();
}

class _NewClassState extends ConsumerState<_NewClass> {
  final title = TextEditingController(),
      coach = TextEditingController(),
      studio = TextEditingController(),
      capacity = TextEditingController(text: '12');
  DateTime starts = DateTime.now().add(const Duration(days: 1));
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final c in [title, coach, studio, capacity]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> choose() async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context,
        initialDate: starts,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: now.add(const Duration(days: 730)));
    if (d == null || !mounted) return;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(starts));
    if (t != null && mounted) {
      setState(
          () => starts = DateTime(d.year, d.month, d.day, t.hour, t.minute));
    }
  }

  Future<void> save() async {
    final n = int.tryParse(capacity.text);
    if ([title, studio, coach].any((c) => c.text.trim().isEmpty) ||
        n == null ||
        n < 1 ||
        n > 1000 ||
        !starts.isAfter(DateTime.now())) {
      setState(() => error =
          'Enter a title, coach, studio, future start and 1–1,000 places.');
      return;
    }
    setState(() => busy = true);
    try {
      await ref.read(classRepositoryProvider).create(
          ref.read(workspaceSessionProvider).tenantId!,
          title.text.trim(),
          coach.text.trim(),
          studio.text.trim(),
          starts,
          n);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'Could not schedule the class.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Schedule a class'),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final field in [
              (title, 'Class name'),
              (coach, 'Coach'),
              (studio, 'Studio'),
              (capacity, 'Capacity')
            ])
              TextField(
                  controller: field.$1,
                  maxLength: 96,
                  decoration: InputDecoration(labelText: field.$2)),
            TextButton(onPressed: choose, child: Text(_when(context, starts))),
            if (error != null) Text(error!)
          ])),
          actions: [
            TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: busy ? null : save, child: const Text('Schedule'))
          ]);
}
