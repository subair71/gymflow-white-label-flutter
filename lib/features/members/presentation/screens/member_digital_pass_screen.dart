import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/workspace_design.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/router/workspace_session.dart';
import '../../../../data/models/member_model.dart';

class MemberDigitalPassScreen extends ConsumerWidget {
  const MemberDigitalPassScreen({super.key, this.memberId, this.home = false});
  final bool home;
  final String? memberId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(workspaceSessionProvider);
    final brand = ref.watch(tenantBrandProvider);
    final id = session.role == 'member' ? session.memberId : memberId;
    return Scaffold(
        appBar: WorkspaceHeader(
            title: home ? 'Member home' : 'Digital pass',
            group: 'Membership',
            subtitle: home ? brand.gymName : 'Show at reception',
            actions: [
              IconButton(
                  onPressed: () => context.push('/account'),
                  icon: const Icon(Icons.account_circle_outlined))
            ]),
        body: id == null || id.isEmpty
            ? const Center(child: Text('Choose a member from the directory.'))
            : StreamBuilder(
                stream: FirebaseFirestore.instance
                    .doc('tenants/${session.tenantId}/members/$id')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                        child: Text('Unable to load this pass.'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final data = snapshot.data!.data();
                  if (data == null) {
                    return const Center(
                        child: Text('Member pass unavailable.'));
                  }
                  final m = MemberModel.fromJson({...data, 'id': id});
                  final expiry = MaterialLocalizations.of(context)
                      .formatMediumDate(m.expiryDate);
                  final active = m.isAccessAllowed;
                  final today = DateTime.now();
                  final days = DateTime.utc(m.expiryDate.year,
                          m.expiryDate.month, m.expiryDate.day)
                      .difference(
                          DateTime.utc(today.year, today.month, today.day))
                      .inDays;
                  if (home) {
                    return ListView(
                        padding: const EdgeInsets.all(18),
                        children: [
                          Text('Hi, ${m.fullName}',
                              style:
                                  Theme.of(context).textTheme.headlineMedium),
                          const SizedBox(height: 16),
                          SummaryPanel(
                              label: m.planName,
                              value:
                                  '${days.clamp(0, days.abs())} days remaining',
                              detail: 'Membership valid until $expiry'),
                          const SizedBox(height: 18),
                          FilledButton(
                              onPressed: () => context.push('/member/pass'),
                              child: const Text('Open digital pass')),
                          const SizedBox(height: 18),
                          Card(
                              child: Column(children: [
                            ListTile(
                                title: const Text('Branch'),
                                subtitle: Text(brand.branchName)),
                            ListTile(
                                title: const Text('Membership status'),
                                trailing: Text(active ? 'Active' : 'Inactive'))
                          ])),
                        ]);
                  }
                  return ListView(padding: const EdgeInsets.all(18), children: [
                    DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFF8D111C),
                                  Color(0xFFAF1922),
                                  Color(0xFFCC3034),
                                  Color(0xFFFFE7E5),
                                  Colors.white
                                ],
                                stops: [
                                  0,
                                  .28,
                                  .5,
                                  .83,
                                  1
                                ]),
                            borderRadius: BorderRadius.circular(18)),
                        child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(children: [
                                    Expanded(
                                        child: Text(brand.gymName.toUpperCase(),
                                            style: const TextStyle(
                                                color: Colors.white))),
                                    Chip(
                                        label: Text(
                                            active ? 'Active' : 'Inactive'))
                                  ]),
                                  const SizedBox(height: 14),
                                  Text(m.fullName,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 27,
                                          fontWeight: FontWeight.bold)),
                                  Text('${m.planName} · ${brand.branchName}',
                                      style:
                                          const TextStyle(color: Colors.white)),
                                  const SizedBox(height: 18),
                                  Card(
                                      color: Colors.white,
                                      child: Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Column(children: [
                                            const Text('MEMBER ACCESS',
                                                style: TextStyle(
                                                    color: Colors.black54)),
                                            const SizedBox(height: 10),
                                            if (active && m.qrToken.isNotEmpty)
                                              FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: QrImageView(
                                                      data: m.qrToken,
                                                      size: 218,
                                                      backgroundColor:
                                                          Colors.white))
                                            else
                                              const Text('Pass inactive',
                                                  style: TextStyle(
                                                      color: Colors.black)),
                                            SelectableText(id,
                                                style: const TextStyle(
                                                    color: Colors.black)),
                                            const Text(
                                                'Show this code at reception',
                                                style: TextStyle(
                                                    color: Colors.black54)),
                                          ]))),
                                  const SizedBox(height: 24),
                                  const Text('VALID THROUGH',
                                      style:
                                          TextStyle(color: Color(0xFF5F3033))),
                                  Text(expiry,
                                      style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF2D2021))),
                                ]))),
                  ]);
                }));
  }
}
