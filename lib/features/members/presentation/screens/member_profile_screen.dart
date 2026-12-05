import '../../../../core/widgets/workspace_design.dart';
import 'add_edit_member_screen.dart';
import 'package:intl/intl.dart';
import '../../../../core/router/workspace_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/status_badge.dart';
import '../providers/member_providers.dart';

class MemberProfileScreen extends ConsumerWidget {
  final String memberId;

  const MemberProfileScreen({super.key, required this.memberId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(firestoreMembersStreamProvider);
    final member =
        records.valueOrNull?.where((m) => m.id == memberId).firstOrNull;
    final role = ref.watch(workspaceSessionProvider).role;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
        appBar: WorkspaceHeader(
            title: 'Member profile',
            group: 'Membership',
            subtitle: '$memberId · Member record'),
        body: member == null
            ? Center(
                child: records.isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Member unavailable'))
            : ListView(padding: const EdgeInsets.all(18), children: [
                ListTile(
                    leading: CircleAvatar(
                        child: Text(member.fullName.isEmpty
                            ? 'M'
                            : member.fullName.characters.first)),
                    title: Text(member.fullName, style: tt.headlineMedium),
                    subtitle: Text(member.id)),
                const SizedBox(height: 16),
                Card(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                const Expanded(child: Text('Membership')),
                                StatusBadge(
                                    label: member.isAccessAllowed
                                        ? 'Active'
                                        : 'Inactive',
                                    tone: BadgeTone.neutral)
                              ]),
                              Text(member.planName, style: tt.headlineMedium),
                              const SizedBox(height: 8),
                              Text(
                                  'Valid until ${DateFormat.yMMMMd().format(member.expiryDate)}'),
                            ]))),
                const SizedBox(height: 16),
                Card(
                    child: Column(children: [
                  ListTile(
                      title: const Text('WhatsApp'),
                      subtitle: Text(member.phone)),
                  ListTile(
                      title: const Text('Expiry reminders'),
                      trailing: Text(
                          member.whatsappReminders ? 'Enabled' : 'Disabled')),
                ])),
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(
                      onPressed: () => context.push(Uri(
                          path: '/member/pass',
                          queryParameters: {'id': member.id}).toString()),
                      child: const Text('Digital pass')),
                  if (role == 'owner')
                    OutlinedButton(
                        onPressed: () => context.push(Uri(
                                path: '/invite',
                                queryParameters: {'memberId': member.id})
                            .toString()),
                        child: const Text('Invite member')),
                  if (role == 'owner' || role == 'staff')
                    OutlinedButton(
                        onPressed: () => context.push(
                            '/members/${Uri.encodeComponent(member.id)}/edit'),
                        child: const Text('Edit')),
                ]),
                const SizedBox(height: 24),
                if (role == 'owner' || role == 'staff')
                  FilledButton(
                      onPressed: () => context.push(
                              Uri(path: '/payments/new', queryParameters: {
                            'memberId': member.id,
                            'memberName': member.fullName,
                            'memberPhone': member.phone
                          }).toString()),
                      child: const Text('Record membership payment')),
              ]));
  }
}

class EditMemberRoute extends ConsumerWidget {
  const EditMemberRoute({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(firestoreMembersStreamProvider);
    final member = records.valueOrNull?.where((m) => m.id == id).firstOrNull;
    return member == null
        ? Scaffold(
            appBar: AppBar(),
            body: Center(
                child: records.isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Member unavailable')))
        : AddEditMemberScreen(key: ValueKey(id), existing: member);
  }
}
