import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/member_providers.dart';

class MemberDigitalPassScreen extends ConsumerWidget {
  const MemberDigitalPassScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final isFrozen = ref.watch(digitalPassFrozenProvider);
    final nonce = ref.watch(digitalPassTokenNonceProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('My gym pass'),
            Text(brand.gymName, style: tt.labelSmall),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: StatusBadge(
              label: isFrozen ? 'Frozen' : 'Active',
              tone: isFrozen ? BadgeTone.warning : BadgeTone.success,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cs.inverseSurface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: cs.secondaryContainer,
                      child: const Text('AM'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Arjun Menon',
                            style: tt.titleMedium?.copyWith(
                              color: cs.onInverseSurface,
                            ),
                          ),
                          Text(
                            '${brand.memberIdPrefix}-1042 · Annual Strength',
                            style: tt.labelMedium?.copyWith(
                              color: cs.onInverseSurface.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      QrImageView(
                        data: '${brand.tenantId}:${brand.memberIdPrefix}-1042:$nonce',
                        size: 130,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Dynamic pass · Valid 05:00 · #$nonce',
                        style: tt.labelMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Expires 15 Oct 2027',
                      style: tt.labelMedium?.copyWith(
                        color: cs.onInverseSurface,
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref
                          .read(digitalPassTokenNonceProvider.notifier)
                          .state = nonce + 1,
                      child: const Text('Refresh QR'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('My bookings', style: tt.titleLarge),
          const SizedBox(height: 8),
          const Card(
            child: Column(
              children: [
                ListTile(
                  title: Text('Morning HIIT & Conditioning'),
                  subtitle: Text('Tue, 01 Dec · 06:00 AM · Main Floor'),
                  trailing: StatusBadge(label: 'Booked', tone: BadgeTone.success),
                ),
                Divider(height: 1),
                ListTile(
                  title: Text('Deadlift Meet'),
                  subtitle: Text('Sun, 06 Dec · 07:00 AM · Ticket ready'),
                  trailing:
                      StatusBadge(label: 'Pass ready', tone: BadgeTone.success),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ref
                      .read(digitalPassFrozenProvider.notifier)
                      .state = !isFrozen,
                  icon: const Icon(Icons.ac_unit, size: 18),
                  label: Text(isFrozen ? 'Unfreeze' : 'Freeze plan'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => context.go('/plans'),
                  icon: const Icon(Icons.upgrade, size: 18),
                  label: const Text('Upgrade plan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
