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
    final members = ref.watch(membersListProvider);
    final member = members.firstWhere(
      (m) => m.id == memberId,
      orElse: () => members.first,
    );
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
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Streak', style: tt.labelMedium),
                        const SizedBox(height: 4),
                        Text('${member.attendanceStreakDays} days',
                            style: tt.headlineMedium),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('This month', style: tt.labelMedium),
                        const SizedBox(height: 4),
                        Text('${member.visitsThisMonth} visits',
                            style: tt.headlineMedium),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              title: Text(member.planName, style: tt.titleMedium),
              subtitle: Text('Expires ${member.expiryDate}'),
              trailing: FilledButton(
                onPressed: () => context.push('/member/pass'),
                child: const Text('Digital pass'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
