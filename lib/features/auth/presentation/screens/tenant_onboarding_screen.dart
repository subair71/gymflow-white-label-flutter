import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../data/repositories/auth_repository.dart';

class TenantOnboardingScreen extends ConsumerStatefulWidget {
  const TenantOnboardingScreen({super.key});

  @override
  ConsumerState<TenantOnboardingScreen> createState() =>
      _TenantOnboardingScreenState();
}

class _TenantOnboardingScreenState
    extends ConsumerState<TenantOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _gymNameCtrl = TextEditingController();
  final _tenantSlugCtrl = TextEditingController();
  final _branchCtrl = TextEditingController(text: 'Main Branch');
  final _prefixCtrl = TextEditingController(text: 'GF');
  final _ownerNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _currency = 'INR';
  Color _brandColor = const Color(0xFFA1000C);
  bool _obscurePassword = true;
  bool _saving = false;

  static const _brandPalette = [
    Color(0xFFA1000C),
    Color(0xFF00508B),
    Color(0xFF15803D),
    Color(0xFF6D28D9),
    Color(0xFFB45309),
    Color(0xFF0F172A),
  ];

  @override
  void dispose() {
    _gymNameCtrl.dispose();
    _tenantSlugCtrl.dispose();
    _branchCtrl.dispose();
    _prefixCtrl.dispose();
    _ownerNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  String _symbolFor(String currency) => switch (currency) {
        'INR' => '₹',
        'AED' => 'AED ',
        'USD' => '\$',
        'GBP' => '£',
        'SAR' => 'SAR ',
        _ => '$currency ',
      };

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final tenantId = _tenantSlugCtrl.text
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9-]'), '-');
      final brandConfig = TenantBrandConfig(
        tenantId: tenantId,
        gymName: _gymNameCtrl.text.trim(),
        branchName: _branchCtrl.text.trim(),
        shiftStatus: 'Open today',
        memberIdPrefix: _prefixCtrl.text.trim().toUpperCase(),
        currencySymbol: _symbolFor(_currency),
        localeCode: _currency == 'INR' ? 'en_IN' : 'en_US',
        slug: tenantId,
        primaryColor: _brandColor,
        primaryContainerColor: _brandColor.withValues(alpha: 0.85),
        subscriptionStatus: 'trial',
        trialEndsAt: DateTime.now().add(const Duration(days: 14)),
      );

      await ref.read(authRepositoryProvider).createTenantOwner(
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
            displayName: _ownerNameCtrl.text.trim(),
            tenantId: tenantId,
            tenantConfig: brandConfig.toJson(),
          );
      ref.read(tenantBrandProvider.notifier).switchTenant(brandConfig);
      if (mounted) context.go('/overview');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create gym: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const currencies = ['INR', 'AED', 'USD', 'GBP', 'SAR'];

    return Scaffold(
      appBar: AppBar(title: const Text('Launch Your Branded Gym')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.storefront_outlined, color: cs.primary),
                        const SizedBox(width: 8),
                        Text('1. Gym Branding', style: tt.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _gymNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Gym Brand Name',
                        hintText: 'e.g., IronPulse Fitness',
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _tenantSlugCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Gym Code (slug)',
                              hintText: 'ironpulse',
                            ),
                            validator: (v) =>
                                (v == null || v.isEmpty) ? 'Required' : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _prefixCtrl,
                            maxLength: 3,
                            decoration: const InputDecoration(
                              labelText: 'ID Prefix',
                              counterText: '',
                            ),
                            validator: (v) =>
                                (v == null || v.isEmpty) ? 'Required' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _branchCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Primary Branch / Location',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Brand Accent Color', style: tt.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      children: _brandPalette.map((color) {
                        final selected = _brandColor == color;
                        return GestureDetector(
                          onTap: () => setState(() => _brandColor = color),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? cs.onSurface
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: selected
                                ? const Icon(Icons.check,
                                    size: 16, color: Colors.white)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Text('Billing Currency', style: tt.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: currencies
                          .map(
                            (c) => ChoiceChip(
                              label: Text(c),
                              selected: _currency == c,
                              onSelected: (_) => setState(() => _currency = c),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.admin_panel_settings_outlined,
                            color: cs.primary),
                        const SizedBox(width: 8),
                        Text('2. Owner Account (14-Day Free Trial)',
                            style: tt.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _ownerNameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Owner Full Name'),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration:
                          const InputDecoration(labelText: 'Owner Email'),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Valid email required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword),
                          icon: Icon(_obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6)
                          ? 'Min 6 characters'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _register,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.rocket_launch_outlined, size: 18),
              label: Text(
                _saving
                    ? 'Creating workspace...'
                    : 'Start 14-Day Free Trial',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
