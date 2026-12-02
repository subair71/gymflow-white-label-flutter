import '../../../../core/router/workspace_session.dart';
import '../../../../core/widgets/fitness_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../members/presentation/providers/member_providers.dart';
import '../providers/operations_providers.dart';

class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(firestoreMembersStreamProvider);
    final attendance = ref.watch(firestoreCheckInsStreamProvider);
    return Scaffold(
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(16), children: [
      BrandHeader(
          trailing: IconButton(
              onPressed: () => context.push('/account'),
              icon: const Icon(Icons.account_circle_outlined))),
      const SizedBox(height: 16),
      const FitnessPhoto(1, 'Training floor'),
      ListTile(
          title: const Text('Live occupancy'),
          leading: const Icon(Icons.meeting_room_outlined),
          onTap: () => context.push('/occupancy')),
      if (ref.watch(workspaceSessionProvider).role == 'owner')
        ListTile(
            title: const Text('Gym performance'),
            leading: const Icon(Icons.insights),
            onTap: () => context.push('/performance')),
      ListTile(
          leading: const Icon(Icons.handyman_outlined),
          title: const Text('Gym operations'),
          subtitle: const Text('Equipment, lockers and stock'),
          onTap: () => context.push('/facilities')),
      ListTile(
          leading: const Icon(Icons.event_note),
          title: const Text('Trial follow-ups'),
          onTap: () => context.push('/leads')),
      ListTile(
          leading: const Icon(Icons.confirmation_number_outlined),
          title: const Text('Redeem a guest pass'),
          onTap: () => context.push('/guests')),
      if (ref.watch(workspaceSessionProvider).role == 'owner')
        ListTile(
            title: const Text('Team permissions'),
            leading: const Icon(Icons.manage_accounts),
            onTap: () => context.push('/team-access')),
      const SizedBox(height: 20),
      members.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('Unable to load members.'),
          data: (items) {
            final due = items
                .where((m) => m.expiryDate
                    .isBefore(DateTime.now().add(const Duration(days: 7))))
                .toList()
              ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('${items.length} members',
                      style: Theme.of(context).textTheme.headlineSmall),
                  FilledButton.icon(
                      onPressed: () => context.push('/members/new'),
                      icon: const Icon(Icons.person_add),
                      label: const Text('Add member')),
                  const SizedBox(height: 16),
                  Text('Overdue or due within 7 days',
                      style: Theme.of(context).textTheme.titleMedium),
                  if (due.isEmpty)
                    const ListTile(title: Text('No renewals due.')),
                  for (final m in due)
                    ListTile(
                        title: Text(m.fullName),
                        subtitle: Text(m.planName),
                        trailing: Text(MaterialLocalizations.of(context)
                            .formatShortDate(m.expiryDate)),
                        onTap: () => context.push('/members/${m.id}')),
                ]);
          }),
      const SizedBox(height: 16),
      Text('Recent check-ins', style: Theme.of(context).textTheme.titleMedium),
      attendance.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('Unable to load attendance.'),
          data: (records) => Column(children: [
                if (records.isEmpty)
                  const ListTile(title: Text('No attendance recorded.')),
                for (final r in records)
                  ListTile(
                      title: Text(r.memberName),
                      subtitle: Text(r.planName),
                      trailing: Text(r.timeLabel),
                      onTap: () => context.push('/members/${r.memberId}')),
              ])),
    ])));
  }
}
