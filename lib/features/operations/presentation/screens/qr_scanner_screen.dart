import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/operations_providers.dart';

class QrScannerScreen extends ConsumerWidget {
  const QrScannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final torchOn = ref.watch(scannerTorchEnabledProvider);
    final manualInput = ref.watch(manualCheckInInputProvider);
    final lastVerified = ref.watch(lastVerifiedMemberProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BrandHeader(
              trailing: StatusBadge(
                label: 'Scan pass',
                tone: BadgeTone.brand,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cs.inverseSurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Align member QR pass',
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onInverseSurface,
                        ),
                      ),
                      IconButton(
                        onPressed: () => ref
                            .read(scannerTorchEnabledProvider.notifier)
                            .state = !torchOn,
                        icon: Icon(
                          torchOn ? Icons.flash_on : Icons.flash_off,
                          color: cs.onInverseSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cs.primary, width: 3),
                    ),
                    child: Icon(
                      Icons.qr_code_2,
                      size: 88,
                      color: cs.onInverseSurface,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => ref
                          .read(checkInsProvider.notifier)
                          .checkInMember('${brand.memberIdPrefix}-1042'),
                      icon: const Icon(Icons.sensors),
                      label: const Text('Simulate member QR scan'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Or enter ${brand.memberIdPrefix} ID / phone number',
              style: tt.labelMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) =>
                        ref.read(manualCheckInInputProvider.notifier).state = v,
                    decoration: InputDecoration(
                      hintText: 'e.g. ${brand.memberIdPrefix}-1189 or 94471...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: manualInput.trim().isEmpty
                      ? null
                      : () => ref
                          .read(checkInsProvider.notifier)
                          .checkInMember(manualInput),
                  child: const Text('Check in'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text('Last verified pass', style: tt.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                title: Row(
                  children: [
                    Text(lastVerified, style: tt.titleMedium),
                    const SizedBox(width: 8),
                    const StatusBadge(
                      label: 'Checked in',
                      tone: BadgeTone.success,
                    ),
                  ],
                ),
                subtitle: Text(
                  'Annual Strength · ${brand.memberIdPrefix}-1042',
                  style: tt.bodyMedium,
                ),
                trailing: TextButton(
                  onPressed: () =>
                      context.push('/members/${brand.memberIdPrefix}-1042'),
                  child: const Text('Profile'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
