import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/workspace_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/router/workspace_session.dart';
import '../../../../core/services/subscription_service.dart';

class SubscriptionPaywallScreen extends ConsumerStatefulWidget {
  const SubscriptionPaywallScreen({super.key});
  @override
  ConsumerState<SubscriptionPaywallScreen> createState() => _PaywallState();
}

class _PaywallState extends ConsumerState<SubscriptionPaywallScreen> {
  List<Package> packages = [];
  Package? selected;
  bool busy = true, storeReady = false;
  String status = '';
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final gym = ref.read(workspaceSessionProvider).tenantId!;
    try {
      final result = await ref.read(subscriptionServiceProvider).packages(gym);
      if (mounted) {
        setState(() {
          packages = result;
          selected = result.firstOrNull;
          status = result.isEmpty ? 'Plans are currently unavailable.' : '';
        });
      }
      final configured = await Purchases.isConfigured;
      if (mounted) storeReady = configured && await Purchases.appUserID == gym;
    } catch (_) {
      if (mounted) {
        setState(
            () => status = 'Google Play is unavailable. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> checkout(Package? package) async {
    setState(() {
      busy = true;
      status = '';
    });
    try {
      await ref
          .read(subscriptionServiceProvider)
          .checkout(ref.read(workspaceSessionProvider).tenantId!, package);
      if (mounted) {
        setState(() => status =
            'Purchase status refreshed. Your gym access is shown above.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => status =
            'Purchase was cancelled or could not be verified. Use Restore if you already paid.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(workspaceSessionProvider);
    return Scaffold(
        appBar: WorkspaceHeader(
            title: 'GymFlow Pro',
            group: 'Branch & billing',
            subtitle: 'Branch subscription',
            actions: [
              IconButton(
                  onPressed: () => context.go('/account'),
                  icon: const Icon(Icons.account_circle_outlined))
            ]),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          SummaryPanel(
              label: 'Branch subscription',
              value: 'GymFlow Pro',
              detail:
                  'Access for the ${ref.watch(tenantBrandProvider).branchName} workspace'),
          if (session.active)
            Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                    'Gym access until ${MaterialLocalizations.of(context).formatMediumDate(session.until!.toLocal())}')),
          const SizedBox(height: 20),
          Text('Billing period', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          for (final p in packages)
            Card(
                child: ListTile(
              leading: Icon(selected == p
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off),
              title: Text(p.storeProduct.title),
              subtitle: Text(p.storeProduct.priceString),
              selected: selected == p,
              onTap: busy ? null : () => setState(() => selected = p),
            )),
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                  'Plans renew automatically until cancelled in Google Play.')),
          FilledButton(
              onPressed:
                  busy || selected == null ? null : () => checkout(selected),
              child: const Text('Continue with Google Play')),
          if (busy) const LinearProgressIndicator(),
          if (status.isNotEmpty) Text(status),
          if (packages.isEmpty && !busy)
            TextButton(
                onPressed: () {
                  setState(() => busy = true);
                  load();
                },
                child: const Text('Retry loading plans')),
          TextButton(
              onPressed: busy || !storeReady ? null : () => checkout(null),
              child: const Text('Restore Google Play purchase')),
          TextButton(
              onPressed: () => launchUrl(
                  Uri.parse(
                      'https://play.google.com/store/account/subscriptions'),
                  mode: LaunchMode.externalApplication),
              child: const Text('Manage subscriptions in Google Play')),
          if (session.active)
            TextButton(
                onPressed: () => context.go('/overview'),
                child: const Text('Open gym')),
        ]));
  }
}
