import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/services/subscription_service.dart';
import '../../../../core/widgets/status_badge.dart';

class SubscriptionPaywallScreen extends ConsumerStatefulWidget {
  const SubscriptionPaywallScreen({super.key});

  @override
  ConsumerState<SubscriptionPaywallScreen> createState() =>
      _SubscriptionPaywallScreenState();
}

class _SubscriptionPaywallScreenState
    extends ConsumerState<SubscriptionPaywallScreen> {
  List<Package> _packages = const [];
  bool _loading = true;
  bool _purchasing = false;
  int _selectedPlan = 1; // 0 = Monthly, 1 = Yearly

  @override
  void initState() {
    super.initState();
    _loadOfferings();
  }

  Future<void> _loadOfferings() async {
    final brand = ref.read(tenantBrandProvider);
    final svc = ref.read(subscriptionServiceProvider);
    await svc.init(tenantId: brand.tenantId);
    final pkgs = await svc.fetchPackages();
    if (mounted) {
      setState(() {
        _packages = pkgs;
        _loading = false;
      });
    }
  }

  Future<void> _subscribe() async {
    final brand = ref.read(tenantBrandProvider);
    setState(() => _purchasing = true);
    try {
      if (_packages.isNotEmpty) {
        final idx = _selectedPlan.clamp(0, _packages.length - 1);
        final ok = await ref.read(subscriptionServiceProvider).purchasePackage(
              package: _packages[idx],
              tenantId: brand.tenantId,
            );
        if (ok && mounted) {
          await ref
              .read(tenantBrandProvider.notifier)
              .saveCustomBrand(brand.copyWith(subscriptionStatus: 'active'));
          if (mounted) context.go('/overview');
          return;
        }
      } else {
        // Preview fallback before Play Console keys are configured
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Add REVENUECAT_ANDROID_KEY to enable live Google Play Billing.',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Purchase failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _purchasing = false);
    }
  }

  Future<void> _restore() async {
    final brand = ref.read(tenantBrandProvider);
    setState(() => _purchasing = true);
    try {
      final ok = await ref
          .read(subscriptionServiceProvider)
          .restorePurchases(tenantId: brand.tenantId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Subscription restored!'
                  : 'No active Google Play subscription found.',
            ),
          ),
        );
        if (ok) context.go('/overview');
      }
    } finally {
      if (mounted) setState(() => _purchasing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = ref.watch(tenantBrandProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('GymFlow Pro Subscription')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [brand.primaryColor, brand.primaryContainerColor],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusBadge(
                  label: '14-DAY FREE TRIAL',
                  tone: BadgeTone.neutral,
                ),
                const SizedBox(height: 12),
                Text(
                  'Your Branded Gym App, Ready to Scale',
                  style: tt.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Unlock unlimited members, custom logo & colors, WhatsApp alerts, and eSSL biometric sync for ${brand.gymName}.',
                  style: tt.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Included in GymFlow Pro', style: tt.titleMedium),
                  const SizedBox(height: 10),
                  const _FeatureRow(
                    icon: Icons.palette_outlined,
                    text: 'Custom gym name, logo, colors & currency',
                  ),
                  const _FeatureRow(
                    icon: Icons.qr_code_scanner_outlined,
                    text: 'Offline QR passes + eSSL biometric sync',
                  ),
                  const _FeatureRow(
                    icon: Icons.chat_outlined,
                    text: 'Automated WhatsApp receipts & expiry nudges',
                  ),
                  const _FeatureRow(
                    icon: Icons.analytics_outlined,
                    text: 'Multi-staff roles, payroll & P&L ledger',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else ...[
            _PlanOptionCard(
              title: 'Monthly Pro',
              price: _packages.isNotEmpty
                  ? _packages.first.storeProduct.priceString
                  : '₹1,499 / month',
              subtitle: 'Cancel anytime on Google Play',
              selected: _selectedPlan == 0,
              onTap: () => setState(() => _selectedPlan = 0),
            ),
            const SizedBox(height: 10),
            _PlanOptionCard(
              title: 'Annual Pro (Save 20%)',
              price: _packages.length > 1
                  ? _packages[1].storeProduct.priceString
                  : '₹14,390 / year',
              subtitle: 'Best value · Priority WhatsApp onboarding',
              badge: 'BEST VALUE',
              selected: _selectedPlan == 1,
              onTap: () => setState(() => _selectedPlan = 1),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _purchasing ? null : _subscribe,
            icon: _purchasing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.verified_outlined, size: 18),
            label: Text(
              _purchasing ? 'Processing...' : 'Start 14-Day Free Trial',
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _purchasing ? null : _restore,
            child: Text(
              'Restore Google Play Purchase',
              style: tt.labelMedium?.copyWith(color: cs.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _FeatureRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _PlanOptionCard extends StatelessWidget {
  final String title;
  final String price;
  final String subtitle;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _PlanOptionCard({
    required this.title,
    required this.price,
    required this.subtitle,
    this.badge,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? cs.primary : cs.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? cs.primary : cs.outline,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(title, style: tt.titleMedium),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          StatusBadge(label: badge!, tone: BadgeTone.brand),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: tt.labelSmall),
                  ],
                ),
              ),
              Text(
                price,
                style: tt.titleMedium?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
