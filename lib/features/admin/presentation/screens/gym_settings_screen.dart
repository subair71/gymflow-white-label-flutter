import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../providers/admin_providers.dart';

class GymSettingsScreen extends ConsumerWidget {
  const GymSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final qrSync = ref.watch(dynamicQrDoorSyncProvider);
    final biometricLock = ref.watch(biometricTurnstileLockProvider);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & white-label brand')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('White-label tenant switcher (Live Preview)',
              style: tt.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                RadioListTile<String>(
                  value: TenantBrandConfig.ultimateFitness.tenantId,
                  groupValue: brand.tenantId,
                  title: const Text('Ultimate Fitness Kunnamkulam'),
                  subtitle: const Text('Signal Crimson (#A1000C) · INR (₹)'),
                  onChanged: (_) => ref
                      .read(tenantBrandProvider.notifier)
                      .switchTenant(TenantBrandConfig.ultimateFitness),
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  value: TenantBrandConfig.ironPeakDubai.tenantId,
                  groupValue: brand.tenantId,
                  title: const Text('IronPeak Athletics Dubai'),
                  subtitle: const Text('Cobalt Blue (#00508B) · AED'),
                  onChanged: (_) => ref
                      .read(tenantBrandProvider.notifier)
                      .switchTenant(TenantBrandConfig.ironPeakDubai),
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  value: TenantBrandConfig.emeraldCore.tenantId,
                  groupValue: brand.tenantId,
                  title: const Text('Emerald Core Gym Kochi'),
                  subtitle: const Text('Athletic Green (#15803D) · INR (₹)'),
                  onChanged: (_) => ref
                      .read(tenantBrandProvider.notifier)
                      .switchTenant(TenantBrandConfig.emeraldCore),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Branch & appearance', style: tt.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Active branch'),
                  subtitle: Text(brand.branchName),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Dark mode'),
                  subtitle: const Text('Switch between light & dark surface'),
                  value: brand.isDarkMode,
                  onChanged: (v) =>
                      ref.read(tenantBrandProvider.notifier).toggleDarkMode(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Access control', style: tt.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Dynamic QR door sync'),
                  subtitle: const Text('Refresh pass every 5 minutes'),
                  value: qrSync,
                  onChanged: (v) => ref
                      .read(dynamicQrDoorSyncProvider.notifier)
                      .state = v,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Biometric turnstile lock'),
                  subtitle: const Text('Block entry when dues > 3 days'),
                  value: biometricLock,
                  onChanged: (v) => ref
                      .read(biometricTurnstileLockProvider.notifier)
                      .state = v,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
