import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/router/workspace_session.dart';
import '../domain/facility_repository.dart';
import '../data/firestore_work_orders.dart';
import '../domain/work_order_repository.dart';
import 'facility_providers.dart';

final workOrderRepo = Provider<WorkOrderRepository>(
    (ref) => FirestoreWorkOrders(FirebaseFirestore.instance));
final workOrders = StreamProvider.autoDispose.family<List<WorkOrder>, String>(
    (ref, g) => ref.watch(workOrderRepo).watch(g));
final equipmentForOrders = StreamProvider.autoDispose
    .family<List<FacilityAsset>, String>((ref, g) => ref
        .watch(facilitiesRepositoryProvider)
        .watch(g, FacilityKind.equipment));

class WorkOrdersScreen extends ConsumerStatefulWidget {
  const WorkOrdersScreen({super.key});
  @override
  ConsumerState<WorkOrdersScreen> createState() => _OrdersState();
}

class _OrdersState extends ConsumerState<WorkOrdersScreen> {
  final issue = TextEditingController(), assigned = TextEditingController();
  String? asset, error;
  bool busy = false;
  DateTime date = DateTime.now().add(const Duration(days: 7));
  @override
  void dispose() {
    issue.dispose();
    assigned.dispose();
    super.dispose();
  }

  Future<void> act(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await task();
      if (mounted) {
        issue.clear();
      }
    } catch (_) {
      if (mounted) {
        setState(() => error =
            'Could not update the work order. Check whether the equipment already has a ticket.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gym = ref.watch(workspaceSessionProvider).tenantId;
    if (gym == null) return const SizedBox.shrink();
    final repo = ref.watch(workOrderRepo);
    return Scaffold(
        appBar: AppBar(title: const Text('Maintenance tickets')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          ExpansionTile(title: const Text('Open a work order'), children: [
            ref.watch(equipmentForOrders(gym)).when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Equipment unavailable.'),
                data: (rows) => Column(children: [
                      DropdownButton<String>(
                          isExpanded: true,
                          hint: const Text('Choose equipment'),
                          value: rows.any((e) => e.id == asset) ? asset : null,
                          items: [
                            for (final e in rows)
                              DropdownMenuItem(
                                  value: e.id, child: Text(e.label))
                          ],
                          onChanged:
                              busy ? null : (v) => setState(() => asset = v)),
                      TextField(
                          controller: issue,
                          maxLength: 240,
                          decoration:
                              const InputDecoration(labelText: 'Issue')),
                      TextField(
                          controller: assigned,
                          maxLength: 96,
                          decoration: const InputDecoration(
                              labelText: 'Assigned technician or team')),
                      TextButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final now = DateTime.now();
                                  final d = await showDatePicker(
                                      context: context,
                                      initialDate: date,
                                      firstDate: DateTime(
                                          now.year, now.month, now.day),
                                      lastDate: DateTime(now.year + 3));
                                  if (d != null && mounted) {
                                    setState(() => date = d);
                                  }
                                },
                          child: Text(
                              'Next inspection · ${DateFormat.yMMMd().format(date)}')),
                      FilledButton(
                          onPressed: busy
                              ? null
                              : () {
                                  final selected = rows
                                      .where((e) => e.id == asset)
                                      .firstOrNull;
                                  if (selected == null ||
                                      issue.text.trim().isEmpty ||
                                      assigned.text.trim().isEmpty) {
                                    setState(() => error =
                                        'Choose equipment, describe the issue and assign a technician.');
                                    return;
                                  }
                                  act(() => repo.open(
                                      gym,
                                      selected.id,
                                      selected.label,
                                      issue.text.trim(),
                                      assigned.text.trim(),
                                      date));
                                },
                          child:
                              const Text('Open ticket and mark out of service'))
                    ])),
          ]),
          if (error != null) Text(error!),
          ref.watch(workOrders(gym)).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Tickets unavailable.'),
              data: (rows) => Column(children: [
                    if (rows.isEmpty)
                      const ListTile(title: Text('No maintenance tickets')),
                    for (final t in rows)
                      ExpansionTile(
                          title: Text(t.label),
                          subtitle: Text('${t.status} · ${t.assigned}'),
                          children: [
                            ListTile(
                                title: Text(t.issue),
                                subtitle: Text(
                                    'Inspection ${DateFormat.yMMMd().format(t.inspection)}')),
                            if (t.status != 'Resolved')
                              OutlinedButton(
                                  onPressed: busy
                                      ? null
                                      : () => act(() => repo.advance(gym, t)),
                                  child: Text(t.status == 'Open'
                                      ? 'Start repair'
                                      : 'Confirm inspection and return to service'))
                          ])
                  ]))
        ]));
  }
}
