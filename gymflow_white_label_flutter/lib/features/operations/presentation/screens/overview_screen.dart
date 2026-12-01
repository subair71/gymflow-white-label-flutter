import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../../core/widgets/kpi_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/operations_providers.dart';

class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final checkIns = ref.watch(checkInsProvider);
    final renewals = ref.watch(renewalsDueProvider);
    final query = ref.watch(overviewSearchQueryProvider).toLowerCase();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final filteredCheckIns = query.isEmpty
        ? checkIns
        : checkIns
            .where((c) =>
                c.memberName.toLowerCase().contains(query) ||
                c.memberId.toLowerCase().contains(query))
            .toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BrandHeader(
              trailing: FilledButton.icon(
                onPressed: () => context.go('/check-in/scanner'),
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: const Text('Check in'),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              onChanged: (v) =>
                  ref.read(overviewSearchQueryProvider.notifier).state = v,
              decoration: InputDecoration(
                hintText: 'Search name, phone, or ${brand.memberIdPrefix} ID...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(Icons.qr_code_scanner, color: cs.primary),
                  onPressed: () => context.go('/check-in/scanner'),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Today's pulse", style: tt.titleLarge),
                Text('Live shift', style: tt.labelMedium),
              ],
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.45,
              children: [
                KpiCard(
                  title: 'Checked in',
                  value: '${44 + checkIns.length}',
                  subtitle: '+6 vs Sun',
                  subtitleColor: AppColors.success,
                  icon: Icons.how_to_reg,
                  iconColor: cs.primary,
                ),
                const KpiCard(
                  title: 'On floor now',
                  value: '19',
                  subtitle: 'Peak 32',
                  subtitleColor: AppColors.lightOutline,
                  icon: Icons.fitness_center,
                  iconColor: AppColors.success,
                ),
                KpiCard(
                  title: 'Collections',
                  value: brand.formatMoney(14500),
                  subtitle: '9 renewals today',
                  subtitleColor: AppColors.lightOutline,
                  icon: Icons.payments_outlined,
                  iconColor: cs.tertiary,
                  onTap: () => context.push('/finance/ledger'),
                ),
                KpiCard(
                  title: 'Due renewals',
                  value: brand.formatMoney(6400),
                  subtitle: '${renewals.length} members due',
                  subtitleColor: AppColors.warning,
                  icon: Icons.schedule,
                  iconColor: AppColors.warning,
                  onTap: () => context.push('/notifications'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.calendar_today, size: 16),
                  label: const Text('Schedule'),
                  onPressed: () => context.push('/schedule'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.person_search, size: 16),
                  label: const Text('Leads'),
                  onPressed: () => context.push('/leads'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.sports, size: 16),
                  label: const Text('Trainers'),
                  onPressed: () => context.push('/trainers'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.trending_up, size: 16),
                  label: const Text('Analytics'),
                  onPressed: () => context.push('/analytics'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.qr_code_2, size: 16),
                  label: const Text('Member Pass'),
                  onPressed: () => context.push('/member/pass'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Text('Renewals due', style: tt.titleLarge),
                const SizedBox(width: 8),
                StatusBadge(
                  label: '${renewals.length}',
                  tone: BadgeTone.brand,
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => context.go('/members'),
                  child: const Text('View all'),
                ),
              ],
            ),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < renewals.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      title: Row(
                        children: [
                          Text(renewals[i].memberName, style: tt.titleMedium),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: renewals[i].dueBadge,
                            tone: renewals[i].isOverdue
                                ? BadgeTone.error
                                : BadgeTone.warning,
                          ),
                        ],
                      ),
                      subtitle: Text(
                        '${renewals[i].planName} · ${brand.formatMoney(renewals[i].amount)}',
                        style: tt.bodyMedium,
                      ),
                      trailing: OutlinedButton(
                        onPressed: () => ref
                            .read(renewalsDueProvider.notifier)
                            .markRenewed(renewals[i].memberId),
                        child: const Text('Renew'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent check-ins', style: tt.titleLarge),
                Text('Live desk log', style: tt.labelMedium),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < filteredCheckIns.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      onTap: () => context.push(
                        '/members/${filteredCheckIns[i].memberId}',
                      ),
                      title: Row(
                        children: [
                          Text(
                            filteredCheckIns[i].memberName,
                            style: tt.titleMedium,
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: filteredCheckIns[i].statusLabel,
                            tone: filteredCheckIns[i].isExpiringSoon
                                ? BadgeTone.warning
                                : BadgeTone.success,
                          ),
                        ],
                      ),
                      subtitle: Text(
                        '${filteredCheckIns[i].planName} · ${filteredCheckIns[i].memberId}',
                        style: tt.bodyMedium,
                      ),
                      trailing: Text(
                        filteredCheckIns[i].timeLabel,
                        style: tt.labelMedium,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
