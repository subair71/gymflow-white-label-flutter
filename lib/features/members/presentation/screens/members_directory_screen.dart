import '../../../../core/widgets/workspace_design.dart';
import 'package:flutter/material.dart';
import '../../../../core/router/workspace_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/member_entities.dart';
import '../providers/member_providers.dart';

class MembersDirectoryScreen extends ConsumerWidget {
  const MembersDirectoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final members = ref.watch(membersListProvider);
    final activeFilter = ref.watch(memberStatusFilterProvider);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: WorkspaceHeader(
          title: 'Members',
          group: 'Membership',
          subtitle: '${brand.branchName} · Directory',
          actions: [
            if (ref.watch(workspaceSessionProvider).role == 'trainer')
              IconButton(
                  onPressed: () => context.push('/account'),
                  icon: const Icon(Icons.account_circle_outlined))
          ]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              onChanged: (v) =>
                  ref.read(memberSearchQueryProvider.notifier).state = v,
              decoration: const InputDecoration(
                hintText: 'Search name, phone or ID',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: activeFilter == null,
                    onSelected: (_) => ref
                        .read(memberStatusFilterProvider.notifier)
                        .state = null,
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Active'),
                    selected: activeFilter == MemberStatus.active,
                    onSelected: (_) => ref
                        .read(memberStatusFilterProvider.notifier)
                        .state = MemberStatus.active,
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Expiring'),
                    selected: activeFilter == MemberStatus.expiring,
                    onSelected: (_) => ref
                        .read(memberStatusFilterProvider.notifier)
                        .state = MemberStatus.expiring,
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Overdue'),
                    selected: activeFilter == MemberStatus.overdue,
                    onSelected: (_) => ref
                        .read(memberStatusFilterProvider.notifier)
                        .state = MemberStatus.overdue,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text('Member directory', style: tt.titleLarge)),
              Text('${members.length} members')
            ]),
            const SizedBox(height: 12),
            if (ref.watch(firestoreMembersStreamProvider).hasError)
              const Text(
                  'Unable to load members. Check your connection or access.')
            else if (ref.watch(firestoreMembersStreamProvider).isLoading)
              const LinearProgressIndicator()
            else if (members.isEmpty)
              const Text('No matching members.'),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < members.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      onTap: () => context.push('/members/${members[i].id}'),
                      leading: CircleAvatar(child: Text(members[i].initials)),
                      title: Text(members[i].name, style: tt.titleMedium),
                      subtitle: Text(
                        '${members[i].id} · ${members[i].planName}',
                        style: tt.bodyMedium,
                      ),
                      trailing: StatusBadge(
                        label: switch (members[i].status) {
                          MemberStatus.active => 'Active',
                          MemberStatus.expiring => 'Expiring',
                          MemberStatus.overdue => 'Overdue',
                        },
                        tone: switch (members[i].status) {
                          MemberStatus.active => BadgeTone.success,
                          MemberStatus.expiring => BadgeTone.warning,
                          MemberStatus.overdue => BadgeTone.error,
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (ref.watch(workspaceSessionProvider).role != 'trainer') ...[
              const SizedBox(height: 20),
              FilledButton(
                  onPressed: () => context.push('/members/new'),
                  child: const Text('Add member')),
            ],
          ],
        ),
      ),
    );
  }
}
