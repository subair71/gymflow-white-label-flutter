import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/workspace_design.dart';
import '../../../members/presentation/providers/member_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final members = ref.watch(firestoreMembersStreamProvider);
    final now = DateTime.now();
    return Scaffold(
        appBar: const WorkspaceHeader(
            title: 'Reminders',
            group: 'Growth & operations',
            subtitle: 'Notifications and WhatsApp'),
        body: ListView(padding: const EdgeInsets.all(18), children: [
          Card(
              child: Column(children: [
            ListTile(
                title: const Text('WhatsApp sender'),
                subtitle: Text(brand.gymName)),
            const Divider(height: 1),
            ListTile(
                title: const Text('Branch'), subtitle: Text(brand.branchName)),
          ])),
          const SizedBox(height: 18),
          Text('Reminder automations',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          const Card(
              child: Column(children: [
            ListTile(
                title: Text('Upcoming expiry'),
                subtitle: Text(
                    'WhatsApp reminder within three days of expiry for members who opted in.')),
            Divider(height: 1),
            ListTile(
                title: Text('Member welcome'),
                subtitle: Text(
                    'Choose whether to send a welcome when adding a member.')),
          ])),
          const SizedBox(height: 18),
          Text('Renewals due', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          members.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Unable to load renewals.'),
              data: (items) {
                final due = items
                    .where((m) =>
                        m.expiryDate.isBefore(now.add(const Duration(days: 7))))
                    .toList()
                  ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
                return Card(
                    child: Column(children: [
                  if (due.isEmpty)
                    const ListTile(title: Text('No renewals due.')),
                  for (final m in due)
                    ListTile(
                        title: Text(m.fullName),
                        subtitle: Text(m.planName),
                        trailing: Text(MaterialLocalizations.of(context)
                            .formatShortDate(m.expiryDate)),
                        onTap: () => context.push('/members/${m.id}'))
                ]));
              }),
        ]));
  }
}
