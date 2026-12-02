import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/workspace_session.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../data/firestore_facility_repository.dart';
import '../domain/facility_repository.dart';

final facilitiesRepositoryProvider = Provider<FacilityRepository>(
    (ref) => FirestoreFacilityRepository(FirebaseFirestore.instance));
final facilityKindProvider =
    StateProvider.autoDispose<FacilityKind>((ref) => FacilityKind.equipment);
final facilitiesProvider =
    StreamProvider.autoDispose<List<FacilityAsset>>((ref) {
  final id = ref.watch(workspaceSessionProvider).tenantId;
  if (id == null) return Stream.value([]);
  return ref
      .watch(facilitiesRepositoryProvider)
      .watch(id, ref.watch(facilityKindProvider));
});

class FacilitiesScreen extends ConsumerWidget {
  const FacilitiesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(facilityKindProvider);
    void edit([FacilityAsset? a]) => showDialog<void>(
        context: context, builder: (_) => _AssetForm(kind: kind, asset: a));
    return Scaffold(
        appBar: AppBar(title: const Text('Gym operations'), actions: [
          IconButton(
              tooltip: 'Add item', onPressed: edit, icon: const Icon(Icons.add))
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const FitnessPhoto(1, 'Equipment floor'),
          const SizedBox(height: 16),
          OutlinedButton.icon(
              onPressed: () => context.push('/retail'),
              icon: const Icon(Icons.point_of_sale),
              label: const Text('Front desk sale and receipts')),
          Wrap(spacing: 8, children: [
            for (final k in FacilityKind.values)
              ChoiceChip(
                  label: Text(k.title),
                  selected: k == kind,
                  onSelected: (_) =>
                      ref.read(facilityKindProvider.notifier).state = k)
          ]),
          ref.watch(facilitiesProvider).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => TextButton(
                  onPressed: () => ref.invalidate(facilitiesProvider),
                  child: const Text('Retry assets')),
              data: (rows) => Column(children: [
                    if (rows.isEmpty)
                      ListTile(
                          title: Text('No ${kind.title.toLowerCase()} yet'),
                          trailing: TextButton(
                              onPressed: edit, child: const Text('Add item'))),
                    for (final a in rows)
                      ListTile(
                          title: Text(a.label),
                          subtitle: Text(kind == FacilityKind.stock
                              ? '${a.quantity} in stock · reorder at ${a.reorder}${a.quantity <= a.reorder ? ' · Low stock' : ''}'
                              : [a.status, if (a.note.isNotEmpty) a.note]
                                  .join(' · ')),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => edit(a))
                  ]))
        ]));
  }
}

class _AssetForm extends ConsumerStatefulWidget {
  final FacilityKind kind;
  final FacilityAsset? asset;
  const _AssetForm({required this.kind, this.asset});
  @override
  ConsumerState<_AssetForm> createState() => _AssetFormState();
}

class _AssetFormState extends ConsumerState<_AssetForm> {
  late final TextEditingController name;
  final qty = TextEditingController(text: '0'),
      reorder = TextEditingController(text: '0');
  late String status, operationId;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.asset?.note ?? '');
    status = widget.asset?.status ?? widget.kind.initial;
    operationId = ref.read(facilitiesRepositoryProvider).newOperationId();
  }

  @override
  void dispose() {
    name.dispose();
    qty.dispose();
    reorder.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final a = widget.asset;
    final text = name.text.trim();
    final n = int.tryParse(qty.text);
    final limit = int.tryParse(reorder.text);
    if ((a == null ||
                status == 'Assigned' ||
                widget.kind == FacilityKind.stock) &&
            text.isEmpty ||
        n == null ||
        n.abs() > 1000000 ||
        limit == null ||
        limit < 0 ||
        limit > 1000000 ||
        a == null && n < 0 ||
        a != null && widget.kind == FacilityKind.stock && n == 0) {
      setState(
          () => error = 'Enter the required details and a valid quantity.');
      return;
    }
    setState(() => busy = true);
    try {
      final repo = ref.read(facilitiesRepositoryProvider);
      final gym = ref.read(workspaceSessionProvider).tenantId!;
      if (a == null) {
        await repo.add(gym, widget.kind, text, n, limit);
      } else if (widget.kind == FacilityKind.stock) {
        await repo.adjustStock(gym, a, n, text, operationId);
      } else {
        await repo.update(gym, a, status, text);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is StateError ? e.message : 'Could not save the change.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.asset;
    final stock = widget.kind == FacilityKind.stock;
    return AlertDialog(
        title: Text(a?.label ?? 'Add item'),
        content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (a != null && !stock)
            DropdownButtonFormField<String>(
                initialValue: status,
                items: [
                  for (final s in widget.kind.states)
                    DropdownMenuItem(value: s, child: Text(s))
                ],
                onChanged: (s) {
                  if (s != null) setState(() => status = s);
                }),
          TextField(
              controller: name,
              maxLength: 120,
              decoration: InputDecoration(
                  labelText: a == null
                      ? 'Name'
                      : stock
                          ? 'Movement reference'
                          : status == 'Assigned'
                              ? 'Assigned member ID'
                              : 'Maintenance note')),
          if (stock)
            TextField(
                controller: qty,
                keyboardType:
                    const TextInputType.numberWithOptions(signed: true),
                decoration: InputDecoration(
                    labelText: a == null
                        ? 'Starting stock'
                        : 'Quantity change (+ / −)')),
          if (stock && a == null)
            TextField(
                controller: reorder,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Reorder level')),
          if (error != null) Text(error!)
        ])),
        actions: [
          TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(onPressed: busy ? null : save, child: const Text('Save'))
        ]);
  }
}
