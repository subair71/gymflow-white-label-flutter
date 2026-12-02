import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/router/workspace_session.dart';
import '../../../../data/models/member_model.dart';

class MemberDigitalPassScreen extends ConsumerWidget {
  const MemberDigitalPassScreen({super.key, this.memberId});
  final String? memberId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(workspaceSessionProvider);
    final id = session.role == 'member' ? session.memberId : memberId;
    return Scaffold(
        appBar: AppBar(title: const Text('Member pass'), actions: [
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
                  return ListView(padding: const EdgeInsets.all(24), children: [
                    Text(m.fullName,
                        style: Theme.of(context).textTheme.headlineSmall),
                    Text(m.planName),
                    Text(
                        'Valid until ${MaterialLocalizations.of(context).formatMediumDate(m.expiryDate)}'),
                    if (m.isAccessAllowed && m.qrToken.isNotEmpty)
                      Center(
                          child: QrImageView(
                              data: m.qrToken,
                              size: 240,
                              backgroundColor: Colors.white))
                    else
                      Text(m.pausedAt(DateTime.now())
                          ? 'Membership paused until ${MaterialLocalizations.of(context).formatMediumDate(m.pauseEnd!.toLocal())}'
                          : 'Pass inactive'),
                    Center(child: SelectableText(id)),
                  ]);
                }));
  }
}
