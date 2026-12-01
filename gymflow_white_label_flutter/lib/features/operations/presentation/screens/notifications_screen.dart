import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/operations_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final rules = ref.watch(reminderRulesProvider);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications & reminders')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Automated sender identity', style: tt.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'All WhatsApp & SMS alerts send under "${brand.gymName}".',
                    style: tt.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Reminder automations', style: tt.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < rules.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  SwitchListTile(
                    value: rules[i].enabled,
                    onChanged: (v) => ref
                        .read(reminderRulesProvider.notifier)
                        .toggleRule(rules[i].id, v),
                    title: Row(
                      children: [
                        Expanded(child: Text(rules[i].title)),
                        StatusBadge(
                          label: rules[i].channel,
                          tone: BadgeTone.neutral,
                        ),
                      ],
                    ),
                    subtitle: Text(rules[i].description),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
