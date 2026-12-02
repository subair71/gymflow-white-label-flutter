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
    return Scaffold(
        appBar: AppBar(title: const Text('Membership payments'), actions: [
          IconButton(
              tooltip: 'Manage membership plans',
              onPressed: () => context.push('/membership-plans'),
              icon: const Icon(Icons.tune))
        ]),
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
              return ListView(children: [
                ListTile(
                    leading: const Icon(Icons.add),
                    title: const Text('Record a payment'),
                    subtitle: const Text('Choose a member from your directory'),
                    onTap: () => context.go('/members')),
                if (snap.data!.docs.isEmpty)
                  const ListTile(title: Text('No payments recorded.')),
                for (final doc in snap.data!.docs)
                  ListTile(
                      title: Text(doc.get('memberName').toString()),
                      subtitle: Text(doc.get('planName').toString()),
                      trailing:
                          Text('${doc.get("currency")} ${doc.get("amount")}')),
              ]);
            }));
  }
}
