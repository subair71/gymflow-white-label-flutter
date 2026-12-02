import 'package:flutter/material.dart';
import '../../../../core/widgets/fitness_layout.dart';
import '../../domain/training_journal.dart';

class ProgressPanel extends StatefulWidget {
  final List<TrainingEntry> entries;
  const ProgressPanel(this.entries, {super.key});
  @override
  State<ProgressPanel> createState() => _ProgressState();
}

class _ProgressState extends State<ProgressPanel> {
  String? selected;
  @override
  Widget build(BuildContext context) {
    final sets =
        widget.entries.where((e) => e.type == 'set' || e.type == 'measurement');
    final labels = sets.map((s) => '${s.name} · ${s.unit}').toSet().toList()
      ..sort();
    if (labels.isEmpty) {
      return const ListTile(
          title: Text('Progress journal'),
          subtitle: Text(
              'Log the same exercise or measurement over time to see a trend.'));
    }
    final label = labels.contains(selected) ? selected! : labels.first;
    final points = sets
        .where((s) => '${s.name} · ${s.unit}' == label)
        .take(12)
        .toList()
        .reversed
        .toList();
    final peak = points.fold<double>(0, (v, e) => v > e.amount ? v : e.amount);
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Progress journal',
                      style: Theme.of(context).textTheme.titleLarge),
                  DropdownButton<String>(
                      value: label,
                      isExpanded: true,
                      items: [
                        for (final l in labels)
                          DropdownMenuItem(value: l, child: Text(l))
                      ],
                      onChanged: (v) => setState(() => selected = v)),
                  SizedBox(
                      height: 90,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (final p in points)
                              Expanded(
                                  child: Semantics(
                                      label:
                                          '${p.name}, ${p.amount} ${p.unit}, ${p.recordedAt.toLocal()}',
                                      child: Container(
                                          height: peak > 0
                                              ? 76 * p.amount / peak
                                              : 0,
                                          margin: const EdgeInsets.symmetric(
                                              horizontal: 2),
                                          decoration: BoxDecoration(
                                              color: forest,
                                              borderRadius:
                                                  BorderRadius.circular(3)))))
                          ])),
                  Text(
                      'Latest  ${points.last.amount} ${points.last.unit}    ·    Highest shown  $peak ${points.last.unit}'),
                ])));
  }
}
