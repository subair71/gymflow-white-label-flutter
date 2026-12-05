import '../../../../core/widgets/workspace_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/member_entities.dart';
import '../providers/member_providers.dart';

class EnquiriesLeadsScreen extends ConsumerWidget {
  const EnquiriesLeadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leads = ref.watch(leadsProvider);
    final stageFilter = ref.watch(leadStageFilterProvider);
    final tt = Theme.of(context).textTheme;

    final filtered = stageFilter == LeadStage.all
        ? leads
        : leads.where((l) => l.stage == stageFilter).toList();

    return Scaffold(
      appBar: const WorkspaceHeader(
          title: 'Enquiries',
          group: 'Growth & operations',
          subtitle: 'Membership leads'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            for (final metric in [
              ('New leads', LeadStage.newLead),
              ('Trials booked', LeadStage.trial)
            ])
              Expanded(
                  child: Card(
                      child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(metric.$1),
                                Text(
                                    '${leads.where((l) => l.stage == metric.$2).length}',
                                    style: tt.displaySmall)
                              ]))))
          ]),
          const SizedBox(height: 20),
          Text('Lead pipeline', style: tt.titleLarge),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final stage in LeadStage.values) ...[
                  FilterChip(
                    label: Text(stage.name),
                    selected: stageFilter == stage,
                    onSelected: (_) => ref
                        .read(leadStageFilterProvider.notifier)
                        .state = stage,
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final lead in filtered) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(lead.name, style: tt.titleMedium),
                              const SizedBox(width: 8),
                              StatusBadge(
                                label: lead.stage.name,
                                tone: lead.stage == LeadStage.converted
                                    ? BadgeTone.success
                                    : BadgeTone.neutral,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${lead.interest} · ${lead.source} · ${lead.phone}',
                            style: tt.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    if (lead.stage != LeadStage.converted)
                      FilledButton(
                        onPressed: () => ref
                            .read(leadsProvider.notifier)
                            .convertLead(lead.id),
                        child: const Text('Convert'),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
