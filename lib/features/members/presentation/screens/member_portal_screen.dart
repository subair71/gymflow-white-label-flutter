import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/status_badge.dart';

class MemberPortalScreen extends ConsumerWidget {
  const MemberPortalScreen({
    super.key,
    this.memberName = 'Member',
    this.planName = 'Monthly Standard',
    this.daysRemaining = 24,
  });

  final String memberName;
  final String planName;
  final int daysRemaining;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final progress = (daysRemaining / 30).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(title: Text(brand.gymName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  brand.primaryColor,
                  brand.primaryContainerColor,
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: brand.primaryColor.withValues(alpha: 0.24),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Welcome, $memberName',
                      style: tt.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const StatusBadge(
                      label: 'ACTIVE',
                      tone: BadgeTone.success,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$planName · ${brand.branchName}',
                  style: tt.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.24),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$daysRemaining days remaining in current cycle',
                  style: tt.labelMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Quick Actions', style: tt.titleLarge),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.45,
            children: [
              _PortalTile(
                icon: Icons.qr_code_2_rounded,
                title: 'Digital QR Pass',
                subtitle: 'Scan at gym gate',
                color: cs.primary,
                onTap: () => context.push('/member/pass'),
              ),
              _PortalTile(
                icon: Icons.fitness_center_rounded,
                title: 'Workout Plan',
                subtitle: 'Today's classes',
                color: cs.tertiary,
                onTap: () => context.push('/schedule'),
              ),
              _PortalTile(
                icon: Icons.autorenew_rounded,
                title: 'Renew Plan',
                subtitle: 'View memberships',
                color: cs.secondary,
                onTap: () => context.go('/plans'),
              ),
              _PortalTile(
                icon: Icons.notifications_outlined,
                title: 'Updates',
                subtitle: 'Alerts & receipts',
                color: cs.primary,
                onTap: () => context.push('/notifications'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PortalTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _PortalTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: tt.titleMedium),
                  Text(subtitle, style: tt.labelSmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
