import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'coaching_providers.dart';

class AssessmentPanel extends ConsumerStatefulWidget {
  final ClientRef client;
  final String? coach;
  const AssessmentPanel(this.client, {this.coach, super.key});
  @override
  ConsumerState<AssessmentPanel> createState() => _AssessmentState();
}

class _AssessmentState extends ConsumerState<AssessmentPanel> {
  final movement = TextEditingController(), notes = TextEditingController();
  DateTime review = DateTime.now().add(const Duration(days: 14));
  bool busy = false;
  String? feedback;
  @override
  void dispose() {
    movement.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ExpansionTile(title: const Text('Training assessments'), children: [
        if (widget.coach != null) ...[
          TextField(
              controller: movement,
              maxLength: 96,
              decoration:
                  const InputDecoration(labelText: 'Movement reviewed')),
          TextField(
              controller: notes,
              maxLength: 800,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Observation shared with the member')),
          TextButton(
              onPressed: () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                    context: context,
                    initialDate: review,
                    firstDate: DateTime(now.year, now.month, now.day),
                    lastDate: DateTime(now.year + 3));
                if (d != null && mounted) setState(() => review = d);
              },
              child:
                  Text('Next review · ${DateFormat.yMMMd().format(review)}')),
          FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (movement.text.trim().isEmpty ||
                          notes.text.trim().isEmpty) {
                        return;
                      }
                      setState(() => busy = true);
                      try {
                        await ref.read(assessmentRepositoryProvider).record(
                            widget.client.gym,
                            widget.client.member,
                            widget.coach!,
                            movement.text.trim(),
                            notes.text.trim(),
                            review);
                        if (mounted) {
                          setState(() {
                            notes.clear();
                            movement.clear();
                            feedback = 'Assessment saved.';
                          });
                        }
                      } catch (_) {
                        if (mounted) {
                          setState(
                              () => feedback = 'Could not save assessment.');
                        }
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              child: const Text('Save assessment')),
          if (feedback != null) Text(feedback!)
        ],
        ref.watch(clientAssessments(widget.client)).when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const Text('Assessments unavailable.'),
            data: (rows) => Column(children: [
                  if (rows.isEmpty)
                    const ListTile(title: Text('No assessments yet')),
                  for (final a in rows)
                    ListTile(
                        title: Text(a.movement),
                        subtitle: Text(
                            '${a.observation}\n${DateFormat.yMMMd().format(a.recorded)} · Review ${DateFormat.yMMMd().format(a.review)}'))
                ]))
      ]);
}
