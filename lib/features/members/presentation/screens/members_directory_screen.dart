import 'package:flutter/material.dart';
import '../../../../core/router/workspace_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/brand_header.dart';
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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BrandHeader(
              trailing: ref.watch(workspaceSessionProvider).role == 'trainer'
                  ? IconButton(
                      onPressed: () => context.push('/account'),
                      icon: const Icon(Icons.account_circle))
                  : FilledButton.icon(
                      onPressed: () => context.push('/members/new'),
                      icon: const Icon(Icons.person_add, size: 18),
                      label: const Text('Add'),
                    ),
            ),
            const SizedBox(height: 14),
            TextField(
              onChanged: (v) =>
                  ref.read(memberSearchQueryProvider.notifier).state = v,
              decoration: InputDecoration(
                hintText: 'Search members or ${brand.memberIdPrefix} ID...',
                prefixIcon: const Icon(Icons.search),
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
                      onTap: () {
                        final path = '/members/${members[i].id}';
                        if (MediaQuery.sizeOf(context).width >= 840 &&
                            GoRouterState.of(context)
                                .uri
                                .path
                                .startsWith('/members/')) {
                          context.replace(path);
                        } else {
                          context.push(path);
                        }
                      },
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
          ],
        ),
      ),
    );
  }
}
