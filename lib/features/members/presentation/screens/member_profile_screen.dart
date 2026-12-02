import '../../../../core/router/workspace_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/member_entities.dart';
import '../providers/member_providers.dart';

class MemberProfileScreen extends ConsumerWidget {
  final String memberId;

  const MemberProfileScreen({super.key, required this.memberId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(gymMembersProvider);
    final member = members.where((m) => m.id == memberId).firstOrNull;
    if (member == null) {
      return Scaffold(
          appBar: AppBar(title: const Text('Member')),
          body: const Center(child: Text('Member unavailable')));
    }
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(member.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(radius: 26, child: Text(member.initials)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(member.name, style: tt.titleLarge),
                        Text('${member.id} · ${member.phone}',
                            style: tt.bodyMedium),
                      ],
                    ),
                  ),
                  StatusBadge(
                    label: member.status.name.toUpperCase(),
                    tone: member.status == MemberStatus.active
                        ? BadgeTone.success
                        : BadgeTone.warning,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (['owner', 'staff']
              .contains(ref.watch(workspaceSessionProvider).role))
            OutlinedButton(
                onPressed: () => context.push(Uri(
                    path: '/agreements',
                    queryParameters: {'member': member.id}).toString()),
                child: const Text('Member documents')),
          if (['owner', 'staff']
              .contains(ref.watch(workspaceSessionProvider).role))
            OutlinedButton(
                onPressed: () => context.push(Uri(
                    path: '/personal-training',
                    queryParameters: {'member': member.id}).toString()),
                child: const Text('PT package and credits')),
          if (['owner', 'staff']
              .contains(ref.watch(workspaceSessionProvider).role))
            OutlinedButton(
                onPressed: () => context.push('/membership-pause/${member.id}'),
                child: const Text('Schedule membership pause')),
          if (['owner', 'staff']
              .contains(ref.watch(workspaceSessionProvider).role))
            OutlinedButton(
                onPressed: () => context.push('/families/${member.id}'),
                child: const Text('Manage as family payer')),
          if (ref.watch(workspaceSessionProvider).role != 'trainer')
            FilledButton(
                onPressed: () => context.push(Uri(
                        path: '/payments/new',
                        queryParameters: {
                          'memberId': member.id,
                          'memberName': member.name,
                          'memberPhone': member.phone
                        }).toString()),
                child: const Text('Record membership payment')),
          if (['owner', 'trainer']
              .contains(ref.watch(workspaceSessionProvider).role))
            OutlinedButton(
                onPressed: () => context.push('/coaching/${member.id}'),
                child: const Text('Coaching program')),
          if (ref.watch(workspaceSessionProvider).role == 'owner')
            TextButton(
                onPressed: () => context.push(Uri(
                    path: '/invite',
                    queryParameters: {'memberId': member.id}).toString()),
                child: const Text('Invite member to app')),
          Card(
            child: ListTile(
              title: Text(member.planName, style: tt.titleMedium),
              subtitle: Text('Expires ${member.expiryDate}'),
              trailing: FilledButton(
                onPressed: () => context.push(Uri(
                    path: '/member/pass',
                    queryParameters: {'id': member.id}).toString()),
                child: const Text('Digital pass'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
