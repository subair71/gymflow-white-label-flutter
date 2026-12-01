import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/admin_providers.dart';

class GymSettingsScreen extends ConsumerStatefulWidget {
  const GymSettingsScreen({super.key});

  @override
  ConsumerState<GymSettingsScreen> createState() => _GymSettingsScreenState();
}

class _GymSettingsScreenState extends ConsumerState<GymSettingsScreen> {
  late final TextEditingController _gymNameCtrl;
  late final TextEditingController _branchCtrl;
  late final TextEditingController _prefixCtrl;
  bool _savingBrand = false;

  static const _palette = [
    Color(0xFFA1000C),
    Color(0xFF00508B),
    Color(0xFF15803D),
    Color(0xFF6D28D9),
    Color(0xFFB45309),
    Color(0xFF0F172A),
  ];

  @override
  void initState() {
    super.initState();
    final brand = ref.read(tenantBrandProvider);
    _gymNameCtrl = TextEditingController(text: brand.gymName);
    _branchCtrl = TextEditingController(text: brand.branchName);
    _prefixCtrl = TextEditingController(text: brand.memberIdPrefix);
  }

  @override
  void dispose() {
    _gymNameCtrl.dispose();
    _branchCtrl.dispose();
    _prefixCtrl.dispose();
    super.dispose();
  }

  Future<void> _uploadLogo() async {
    if (kIsWeb) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      imageQuality: 85,
    );
    if (picked == null) return;
    setState(() => _savingBrand = true);
    try {
      final brand = ref.read(tenantBrandProvider);
      final storageRef = FirebaseStorage.instance
          .ref('tenants/${brand.tenantId}/brand/logo.jpg');
      await storageRef.putFile(File(picked.path));
      final url = await storageRef.getDownloadURL();
      await ref
          .read(tenantBrandProvider.notifier)
          .saveCustomBrand(brand.copyWith(logoUrl: url));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gym logo updated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Logo upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingBrand = false);
    }
  }

  Future<void> _saveBrand() async {
    setState(() => _savingBrand = true);
    try {
      final brand = ref.read(tenantBrandProvider);
      await ref.read(tenantBrandProvider.notifier).saveCustomBrand(
            brand.copyWith(
              gymName: _gymNameCtrl.text.trim(),
              branchName: _branchCtrl.text.trim(),
              memberIdPrefix: _prefixCtrl.text.trim().toUpperCase(),
            ),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Custom branding saved')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingBrand = false);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This permanently deletes your login profile from this device and Firebase. Gym member records remain intact for your team.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(authRepositoryProvider).deleteAccount();
      if (mounted) context.go('/login');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Re-authenticate before deleting: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = ref.watch(tenantBrandProvider);
    final qrSync = ref.watch(dynamicQrDoorSyncProvider);
    final biometricLock = ref.watch(biometricTurnstileLockProvider);
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & White-Label Brand')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.workspace_premium_outlined,
                  color: cs.primary),
              title: const Text('GymFlow Pro Subscription'),
              subtitle: Text('Status: ${brand.subscriptionStatus.toUpperCase()}'),
              trailing: StatusBadge(
                label: brand.hasActiveAccess ? 'ACTIVE' : 'UPGRADE',
                tone:
                    brand.hasActiveAccess ? BadgeTone.success : BadgeTone.warning,
              ),
              onTap: () => context.push('/subscribe'),
            ),
          ),
          const SizedBox(height: 16),
          Text('Customize your gym app', style: tt.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _gymNameCtrl,
                    decoration: const InputDecoration(labelText: 'Gym Name'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _branchCtrl,
                    decoration: const InputDecoration(labelText: 'Branch Name'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _prefixCtrl,
                    maxLength: 3,
                    decoration: const InputDecoration(
                      labelText: 'Member ID Prefix',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Primary Accent Color', style: tt.labelMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: _palette
                        .map(
                          (c) => GestureDetector(
                            onTap: () => ref
                                .read(tenantBrandProvider.notifier)
                                .updatePrimaryColor(c),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: brand.primaryColor == c
                                      ? cs.onSurface
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _savingBrand ? null : _uploadLogo,
                          icon: const Icon(Icons.image_outlined, size: 18),
                          label: const Text('Upload Logo'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _savingBrand ? null : _saveBrand,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: Text(_savingBrand ? 'Saving...' : 'Save'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Demo tenant presets (Live Preview)', style: tt.titleLarge),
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
          Text('Appearance & access control', style: tt.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Dark mode'),
                  subtitle: const Text('Switch between light & dark surface'),
                  value: brand.isDarkMode,
                  onChanged: (v) =>
                      ref.read(tenantBrandProvider.notifier).toggleDarkMode(v),
                ),
                const Divider(height: 1),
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
          const SizedBox(height: 16),
          Text('Account', style: tt.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Sign out'),
                  onTap: () async {
                    await ref.read(authRepositoryProvider).signOut();
                    if (mounted) context.go('/login');
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.delete_forever_outlined, color: cs.error),
                  title: Text(
                    'Delete my account',
                    style: TextStyle(color: cs.error),
                  ),
                  subtitle: const Text('Required for Google Play compliance'),
                  onTap: _confirmDeleteAccount,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
