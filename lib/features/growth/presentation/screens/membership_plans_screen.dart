import 'package:intl/intl.dart';
import '../../../operations/presentation/providers/dashboard_revenue_provider.dart';
import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/workspace_design.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/workspace_session.dart';

class MembershipPlansScreen extends ConsumerWidget {
  const MembershipPlansScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gym = ref.watch(workspaceSessionProvider).tenantId;
    final revenue = ref.watch(dashboardRevenueProvider);
    final brand = ref.watch(tenantBrandProvider);
    return Scaffold(
        appBar: const WorkspaceHeader(
            title: 'Payments',
            group: 'Branch & billing',
            subtitle: 'Membership payments'),
        body: StreamBuilder(
            stream: FirebaseFirestore.instance
                .collection('tenants/$gym/payments')
                .orderBy('paidAt', descending: true)
                .limit(100)
                .snapshots(),
            builder: (context, snap) {
              if (snap.hasError) {
                return const Center(child: Text('Unable to load payments.'));
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return ListView(padding: const EdgeInsets.all(18), children: [
                SummaryPanel(
                    label:
                        '${DateFormat.MMMM().format(DateTime.now())} collections',
                    value: revenue.when(
                        data: (r) => brand.formatMoney(r.monthTotal),
                        error: (_, __) => '—',
                        loading: () => '…'),
                    detail: brand.branchName),
                const SizedBox(height: 22),
                Text('Recent payments',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                Card(
                    child: Column(children: [
                  if (snap.data!.docs.isEmpty)
                    const ListTile(title: Text('No payments recorded.')),
                  for (final doc in snap.data!.docs)
                    ListTile(
                        leading: Text(_date(doc.data()['paidAt'])),
                        title: Text(
                            doc.data()['memberName']?.toString() ?? 'Member'),
                        subtitle:
                            Text(doc.data()['planName']?.toString() ?? ''),
                        trailing: Text(
                            '${doc.data()['currency'] ?? ''} ${doc.data()['amount'] ?? ''}')),
                ])),
                const SizedBox(height: 20),
                FilledButton(
                    onPressed: () => context.go('/members'),
                    child: const Text('Record a payment')),
              ]);
            }));
  }

  String _date(Object? value) {
    final date = value is String ? DateTime.tryParse(value) : null;
    return date == null ? '' : DateFormat('dd\nMMM').format(date.toLocal());
  }
}
