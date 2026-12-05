import '../../../../core/widgets/workspace_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/status_badge.dart';
import '../providers/growth_providers.dart';

class TrainersPtScreen extends ConsumerWidget {
  const TrainersPtScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trainers = ref.watch(trainersProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const WorkspaceHeader(
          title: 'Trainers & PT',
          group: 'Growth & operations',
          subtitle: 'Personal training assignments'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SummaryPanel(
              label: 'Training team',
              value: '${trainers.length} trainers',
              detail:
                  '${trainers.fold<int>(0, (sum, t) => sum + t.activeClients)} PT clients'),
          const SizedBox(height: 16),
          Text('Client assignments', style: tt.titleLarge),
          const SizedBox(height: 12),
          for (final t in trainers) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(t.name, style: tt.titleMedium),
                        StatusBadge(
                          label: '${t.activeClients}/${t.maxClients} clients',
                          tone: t.activeClients >= t.maxClients
                              ? BadgeTone.warning
                              : BadgeTone.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(t.specialty, style: tt.bodyMedium),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: t.activeClients / t.maxClients,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(9999),
                      color: cs.primary,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: t.activeClients >= t.maxClients
                            ? null
                            : () => ref
                                .read(trainersProvider.notifier)
                                .assignClient(t.id),
                        child: const Text('Assign PT client'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
