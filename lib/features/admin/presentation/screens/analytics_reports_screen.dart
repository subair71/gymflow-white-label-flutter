import '../../../../core/widgets/workspace_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/tenant_brand_config.dart';

class AnalyticsReportsScreen extends ConsumerWidget {
  const AnalyticsReportsScreen({super.key});

  static const _weeklyCheckIns = [0.80, 0.72, 0.86, 0.74, 0.82, 0.85, 0.48];
  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const WorkspaceHeader(
          title: 'Analytics',
          group: 'Branch & billing',
          subtitle: 'Branch reports'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            Expanded(
                child: SummaryPanel(
                    label: 'Net revenue',
                    value: brand.formatMoney(7650),
                    detail: 'This month')),
            const SizedBox(width: 8),
            const Expanded(
                child: SummaryPanel(
                    label: 'Retention rate',
                    value: '89%',
                    detail: 'This month'))
          ]),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Weekly attendance', style: tt.titleLarge),
              Text('Avg 54 / day', style: tt.labelMedium),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < _weeklyCheckIns.length; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    heightFactor: _weeklyCheckIns[i],
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: i == 6
                                            ? cs.secondaryContainer
                                            : cs.primary,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                          top: Radius.circular(6),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(_dayLabels[i], style: tt.labelSmall),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('Revenue breakdown', style: tt.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Membership renewals'),
                  trailing:
                      Text(brand.formatMoney(118000), style: tt.titleMedium),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Personal training (PT)'),
                  trailing:
                      Text(brand.formatMoney(38100), style: tt.titleMedium),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Events & workshops'),
                  trailing:
                      Text(brand.formatMoney(28400), style: tt.titleMedium),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
