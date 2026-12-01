import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/growth_providers.dart';

class MembershipPlansScreen extends ConsumerWidget {
  const MembershipPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final plans = ref.watch(plansListProvider);
    final tabIdx = ref.watch(billingTabIndexProvider);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BrandHeader(
              trailing: FilledButton.icon(
                onPressed: () => context.push('/analytics'),
                icon: const Icon(Icons.trending_up, size: 18),
                label: const Text('Reports'),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Active Plans')),
                ButtonSegment(value: 1, label: Text('Admin & Growth')),
              ],
              selected: {tabIdx},
              onSelectionChanged: (s) =>
                  ref.read(billingTabIndexProvider.notifier).state = s.first,
            ),
            const SizedBox(height: 16),
            if (tabIdx == 0)
              for (final p in plans) ...[
                Card(
                  child: ListTile(
                    title: Row(
                      children: [
                        Expanded(child: Text(p.name, style: tt.titleMedium)),
                        if (p.includesPt)
                          const StatusBadge(
                            label: 'PT',
                            tone: BadgeTone.brand,
                          ),
                      ],
                    ),
                    subtitle: Text(
                      '${p.durationLabel} · ${p.activeMembers} active members',
                      style: tt.bodyMedium,
                    ),
                    trailing: Text(
                      brand.formatMoney(p.price),
                      style: tt.titleMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ]
            else
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.account_balance_wallet),
                      title: const Text('Expenses & finance ledger'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/finance/ledger'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.confirmation_number),
                      title: const Text('Events & ticketing'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/events'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.link),
                      title: const Text('Online presence & public links'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/online-presence'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.badge_outlined),
                      title: const Text('Staff permissions & payroll'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/staff'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text('White-label branding & settings'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/settings'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
