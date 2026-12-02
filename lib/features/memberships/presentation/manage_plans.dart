import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/tenant_brand_config.dart';
import '../../../core/router/workspace_session.dart';
import '../data/firestore_membership_plans.dart';

class ManagePlans extends ConsumerStatefulWidget {
  const ManagePlans({super.key});
  @override
  ConsumerState<ManagePlans> createState() => _ManageState();
}

class _ManageState extends ConsumerState<ManagePlans> {
  final name = TextEditingController(),
      term = TextEditingController(text: '30'),
      price = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    term.dispose();
    price.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final n = name.text.trim(),
        d = int.tryParse(term.text),
        v = double.tryParse(price.text);
    if (n.isEmpty ||
        d == null ||
        d < 1 ||
        d > 3660 ||
        v == null ||
        !v.isFinite ||
        v <= 0) {
      setState(() =>
          error = 'Enter a name, positive fee and a term of 1–3,660 days.');
      return;
    }
    setState(() => busy = true);
    try {
      await ref
          .read(membershipPlansProvider)
          .create(ref.read(workspaceSessionProvider).tenantId!, n, d, v);
      if (mounted) {
        name.clear();
        price.clear();
        setState(() => error = null);
      }
    } catch (_) {
      if (mounted) setState(() => error = 'Could not save this plan.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = ref.watch(tenantBrandProvider).currencySymbol;
    return Scaffold(
        appBar: AppBar(title: const Text('Membership plans')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          ref.watch(availablePlansProvider).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Could not load plans.'),
              data: (items) => Column(children: [
                    for (final p in items)
                      ListTile(
                          title: Text(p.name),
                          subtitle: Text('${p.days} days'),
                          trailing: Text(p.price == null
                              ? 'Open amount'
                              : '$currency${p.price!.toStringAsFixed(2)}'))
                  ])),
          const Divider(),
          Text('Create a plan', style: Theme.of(context).textTheme.titleLarge),
          TextField(
              controller: name,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Plan name')),
          TextField(
              controller: term,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Duration (days)')),
          TextField(
              controller: price,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Fee ($currency)')),
          if (error != null) Text(error!),
          FilledButton(
              onPressed: busy ? null : save,
              child: const Text('Create membership plan'))
        ]));
  }
}
