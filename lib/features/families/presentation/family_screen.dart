import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/tenant_brand_config.dart';
import '../../../core/router/workspace_session.dart';
import '../../members/presentation/providers/member_providers.dart';
import '../data/firebase_family_repository.dart';
import '../domain/family_repository.dart';

final familyRepositoryProvider = Provider<FamilyRepository>((ref) =>
    FirebaseFamilyRepository(
        FirebaseFirestore.instance, FirebaseFunctions.instance));
final familyPlanProvider = StreamProvider.autoDispose
    .family<FamilyPlan, ({String gym, String payer})>(
        (ref, k) => ref.watch(familyRepositoryProvider).watch(k.gym, k.payer));

class FamilyScreen extends ConsumerStatefulWidget {
  final String payer;
  const FamilyScreen(this.payer, {super.key});
  @override
  ConsumerState<FamilyScreen> createState() => _FamilyState();
}

class _FamilyState extends ConsumerState<FamilyScreen> {
  String? member, error, request;
  String method = 'Cash';
  bool consent = false, busy = false;
  final days = TextEditingController(text: '30'),
      price = TextEditingController();
  @override
  void dispose() {
    days.dispose();
    price.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await task();
      if (mounted) {
        setState(() {
          member = null;
          consent = false;
          request = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error =
            'Could not update the family. Check the current group and try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gym = ref.watch(workspaceSessionProvider).tenantId;
    if (gym == null) return const SizedBox.shrink();
    final repo = ref.watch(familyRepositoryProvider),
        all = ref.watch(gymMembersProvider),
        currency = ref.watch(tenantBrandProvider).currencySymbol;
    final names = {for (final m in all) m.id: m.name};
    return Scaffold(
        appBar: AppBar(title: const Text('Family membership')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (error != null) Text(error!),
          ref.watch(familyPlanProvider((gym: gym, payer: widget.payer))).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Group unavailable.'),
              data: (p) {
                final candidates = all.where((v) => !p.members.contains(v.id));
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(
                          title: Text(names[p.payer] ?? p.payer),
                          subtitle: const Text('Primary payer')),
                      if (p.renewal != null)
                        Text(
                            'Shared renewal · ${DateFormat.yMMMd().format(p.renewal!.toLocal())}'),
                      for (final id in p.members.where((id) => id != p.payer))
                        ListTile(
                            title: Text(names[id] ?? id),
                            trailing: TextButton(
                                onPressed: busy
                                    ? null
                                    : () async {
                                        final confirmed = await showDialog<
                                                bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                                    title: const Text(
                                                        'Remove from family?'),
                                                    content:
                                                        Text(names[id] ?? id),
                                                    actions: [
                                                      TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, false),
                                                          child: const Text(
                                                              'Cancel')),
                                                      FilledButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, true),
                                                          child: const Text(
                                                              'Remove'))
                                                    ]));
                                        if (confirmed == true && mounted) {
                                          await run(() =>
                                              repo.remove(gym, p.payer, id));
                                        }
                                      },
                                child: const Text('Remove'))),
                      DropdownButton<String>(
                          value: candidates.any((v) => v.id == member)
                              ? member
                              : null,
                          hint: const Text('Choose another adult member'),
                          isExpanded: true,
                          items: [
                            for (final m in candidates)
                              DropdownMenuItem(value: m.id, child: Text(m.name))
                          ],
                          onChanged:
                              busy ? null : (v) => setState(() => member = v)),
                      CheckboxListTile(
                          value: consent,
                          onChanged: busy
                              ? null
                              : (v) => setState(() => consent = v ?? false),
                          title: const Text(
                              'Both adults agreed to this family billing group')),
                      OutlinedButton(
                          onPressed: busy || member == null || !consent
                              ? null
                              : () =>
                                  run(() => repo.link(gym, p.payer, member!)),
                          child: const Text('Link member')),
                      if (p.members.length > 1)
                        ExpansionTile(
                            title: const Text('Record a family renewal'),
                            children: [
                              const Text(
                                  'The new term begins at the latest current expiry in this group. Each member keeps their own pass.'),
                              TextField(
                                  controller: days,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                      labelText: 'Term in days')),
                              TextField(
                                  controller: price,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: InputDecoration(
                                      labelText:
                                          'Total amount received ($currency)')),
                              Wrap(spacing: 8, children: [
                                for (final v in ['Cash', 'Card', 'UPI'])
                                  ChoiceChip(
                                      label: Text(v),
                                      selected: v == method,
                                      onSelected: busy
                                          ? null
                                          : (_) => setState(() => method = v))
                              ]),
                              FilledButton(
                                  onPressed: busy
                                      ? null
                                      : () async {
                                          final n = int.tryParse(days.text),
                                              v = double.tryParse(price.text);
                                          if (n == null ||
                                              n < 1 ||
                                              n > 730 ||
                                              v == null ||
                                              !v.isFinite ||
                                              v <= 0 ||
                                              v > 10000000 ||
                                              !RegExp(r'^\d+(\.\d{1,2})?$')
                                                  .hasMatch(price.text)) {
                                            setState(() => error =
                                                'Enter 1–730 days and a positive amount.');
                                            return;
                                          }
                                          final yes = await showDialog<bool>(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                      title: const Text(
                                                          'Confirm family renewal'),
                                                      content: Text(
                                                          '${p.members.length} members · $n days · $currency ${v.toStringAsFixed(2)} · $method'),
                                                      actions: [
                                                        TextButton(
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                    ctx, false),
                                                            child: const Text(
                                                                'Cancel')),
                                                        FilledButton(
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                    ctx, true),
                                                            child: const Text(
                                                                'Record payment'))
                                                      ]));
                                          if (yes == true && mounted) {
                                            request ??= repo.requestId();
                                            await run(() => repo.renew(
                                                gym,
                                                p,
                                                request!,
                                                n,
                                                (v * 100).round(),
                                                method));
                                          }
                                        },
                                  child: const Text('Review payment'))
                            ])
                    ]);
              })
        ]));
  }
}
