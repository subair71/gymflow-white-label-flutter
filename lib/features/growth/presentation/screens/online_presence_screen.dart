import '../../../../core/widgets/workspace_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/tenant_brand_config.dart';

class OnlinePresenceScreen extends ConsumerWidget {
  const OnlinePresenceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const WorkspaceHeader(
          title: 'Public links',
          group: 'Growth & operations',
          subtitle: 'Branch website and enquiries'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SummaryPanel(
              label: 'Public branch profile',
              value: brand.gymName,
              detail: brand.branchName),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Public white-label microsite', style: tt.titleMedium),
                  const SizedBox(height: 6),
                  Text('https://gymflow.app/${brand.slug}',
                      style: tt.bodyMedium),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.share, size: 18),
                    label: const Text('Share gym signup link'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.chat_outlined),
                  title: const Text('WhatsApp trial enquiry link'),
                  subtitle: Text('Auto-routes leads to ${brand.gymName}'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Google Maps branch pin'),
                  subtitle: Text(brand.branchName),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
