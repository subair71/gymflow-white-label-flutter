import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/workspace_session.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../domain/gym_report.dart';
import '../data/firestore_gym_reports.dart';

final gymReportsProvider = Provider<GymReports>(
    (ref) => FirestoreGymReports(FirebaseFirestore.instance));
final reportDaysProvider = StateProvider.autoDispose<int>((ref) => 7);
final gymReportProvider = FutureProvider.autoDispose((ref) {
  final gym = ref.watch(workspaceSessionProvider).tenantId!;
  return ref
      .watch(gymReportsProvider)
      .period(gym, DateTime.now(), ref.watch(reportDaysProvider));
});

class GymReportScreen extends ConsumerWidget {
  const GymReportScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
      appBar: AppBar(title: const Text('Gym performance')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const FitnessPhoto(1, 'Gym performance'),
        OutlinedButton(
            onPressed: () => context.push('/activity-log'),
            child: const Text('View activity log')),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final d in [7, 30, 90])
            ChoiceChip(
                label: Text('$d days'),
                selected: ref.watch(reportDaysProvider) == d,
                onSelected: (_) =>
                    ref.read(reportDaysProvider.notifier).state = d)
        ]),
        ref.watch(gymReportProvider).when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => TextButton(
                onPressed: () => ref.invalidate(gymReportProvider),
                child: const Text('Retry report')),
            data: (r) {
              final peak = r.dailyVisits.fold<int>(1, (a, b) => a > b ? a : b);
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                        title: Text('${r.visits} visits'),
                        subtitle: Text('${r.uniqueVisitors} unique members')),
                    Semantics(
                        label: 'Daily visits: ${r.dailyVisits.join(', ')}',
                        child: SizedBox(
                            height: 100,
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (final count in r.dailyVisits)
                                    Expanded(
                                        child: Container(
                                            height: 96 * count / peak,
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: .5),
                                            color: forest))
                                ]))),
                    ListTile(
                        title: const Text('Physical membership payments'),
                        subtitle: Text('${r.renewals} receipts')),
                    for (final v in r.receiptsByCurrency.entries)
                      ListTile(
                          title: Text(v.key),
                          trailing: Text(v.value.toStringAsFixed(2))),
                    ListTile(
                        title: const Text('Overdue or due within 7 days'),
                        trailing: Text('${r.renewalsDue}')),
                    OutlinedButton.icon(
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy report as CSV'),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: r.csv()));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Report copied')));
                          }
                        })
                  ]);
            })
      ]));
}
