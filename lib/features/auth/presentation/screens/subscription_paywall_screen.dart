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
  bool busy = true, storeReady = false;
  String status = '';
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final session = ref.read(workspaceSessionProvider);
    final gym = session.billingCustomer ?? session.tenantId!;
    final slot = session.billingSlot;
    try {
      final result =
          await ref.read(subscriptionServiceProvider).packages(gym, slot: slot);
      if (mounted) {
        setState(() {
          packages = result;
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
      final session = ref.read(workspaceSessionProvider);
      await ref.read(subscriptionServiceProvider).checkout(
          session.billingCustomer ?? session.tenantId!,
          session.tenantId!,
          package);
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
        appBar: AppBar(title: const Text('GymFlow Pro'), actions: [
          IconButton(
              onPressed: () => context.go('/account'),
              icon: const Icon(Icons.account_circle_outlined))
        ]),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text(
              session.active
                  ? 'Gym access until ${MaterialLocalizations.of(context).formatMediumDate(session.until!.toLocal())}'
                  : 'Choose a gym subscription',
              style: Theme.of(context).textTheme.titleLarge),
          TextButton(
              onPressed: busy ? null : () => context.go('/branches'),
              child: const Text('Switch branch')),
          Text('Branch · ${session.tenantId}'),
          const Text(
              'One subscription covers this branch’s gym team, member directory, digital passes and attendance. Plans renew automatically until cancelled in Google Play.'),
          for (final p in packages)
            Padding(
                padding: const EdgeInsets.only(top: 12),
                child: FilledButton(
                    onPressed: busy ? null : () => checkout(p),
                    child: Text(
                        '${p.storeProduct.priceString} / ${p.packageType == PackageType.monthly ? "month" : "year"}'))),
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
