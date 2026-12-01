import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
  final _ownerNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _currency = 'AED';
  bool _obscurePassword = true;
  bool _saving = false;

  @override
  void dispose() {
    _gymNameCtrl.dispose();
    _tenantSlugCtrl.dispose();
    _ownerNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(authRepositoryProvider).createTenantOwner(
            tenantId: _tenantSlugCtrl.text.trim().toLowerCase(),
            gymName: _gymNameCtrl.text.trim(),
            ownerName: _ownerNameCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
            currency: _currency,
          );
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
    const currencies = ['AED', 'INR', 'USD', 'GBP', 'SAR'];

    return Scaffold(
      appBar: AppBar(title: const Text('Setup Your Gym')),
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
                        Text('1. Gym Identity', style: tt.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _gymNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Gym Brand Name',
                        hintText: 'e.g., IronPulse Fitness Dubai',
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _tenantSlugCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tenant ID (slug)',
                        hintText: 'e.g., ironpulse-dubai',
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Required' : null,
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
                        Text('2. Owner Account', style: tt.titleMedium),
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
              label: Text(_saving
                  ? 'Creating workspace...'
                  : 'Create Gym & Launch'),
            ),
          ],
        ),
      ),
    );
  }
}
