import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/tenant_brand_config.dart';
import '../../../core/router/workspace_session.dart';
import '../domain/retail_repository.dart';
import 'retail_providers.dart';

String _money(String currency, int minor) =>
    '${currency.trim()} ${(minor / 100).toStringAsFixed(2)}';

class RetailScreen extends ConsumerStatefulWidget {
  const RetailScreen({super.key});
  @override
  ConsumerState<RetailScreen> createState() => _RetailState();
}

class _RetailState extends ConsumerState<RetailScreen> {
  final basket = <String, BasketItem>{};
  String method = 'Cash';
  bool busy = false;
  String? id, error;
  Future<void> checkout() async {
    if (busy || basket.isEmpty) return;
    final repo = ref.read(retailRepoProvider);
    id ??= repo.newReceiptId();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await repo.checkout(id!, method, basket.values.toList());
      if (mounted) {
        setState(() {
          basket.clear();
          id = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error =
            'Could not confirm this sale. Check receipts and stock, then retry.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(workspaceSessionProvider).tenantId,
        currency = ref.watch(tenantBrandProvider).currencySymbol;
    if (g == null) return const SizedBox.shrink();
    return Scaffold(
        appBar: AppBar(title: const Text('Front desk sale')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Stock', style: Theme.of(context).textTheme.titleLarge),
          ref.watch(retailStock(g)).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Stock unavailable.'),
              data: (stock) => Column(children: [
                    if (stock.isEmpty)
                      const ListTile(
                          title: Text('Add stock in Gym operations first.')),
                    for (final item in stock)
                      ListTile(
                          title: Text(item.label),
                          subtitle: Text('${item.stock} in stock'),
                          trailing: IconButton(
                              tooltip: 'Add to basket',
                              icon: const Icon(Icons.add_shopping_cart),
                              onPressed: busy || item.stock == 0
                                  ? null
                                  : () async {
                                      final line = await showDialog<BasketItem>(
                                          context: context,
                                          builder: (_) => _SaleLine(
                                              item, basket[item.id], currency));
                                      if (line != null && mounted) {
                                        setState(() {
                                          basket[item.id] = line;
                                          id = null;
                                        });
                                      }
                                    }))
                  ])),
          Text('Basket', style: Theme.of(context).textTheme.titleLarge),
          for (final line in basket.values)
            ListTile(
                title: Text(line.item.label),
                subtitle: Text(
                    '${line.quantity} × ${_money(currency, line.unitMinor)}'),
                trailing: IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: busy
                        ? null
                        : () => setState(() {
                              basket.remove(line.item.id);
                              id = null;
                            }))),
          Wrap(spacing: 8, children: [
            for (final m in ['Cash', 'UPI', 'Card'])
              ChoiceChip(
                  label: Text(m),
                  selected: m == method,
                  onSelected: busy ? null : (_) => setState(() => method = m))
          ]),
          if (error != null) Text(error!),
          FilledButton(
              onPressed: busy || basket.isEmpty ? null : checkout,
              child: Text(
                  'Record sale · ${_money(currency, basket.values.fold<int>(0, (v, l) => v + l.total))}')),
          const SizedBox(height: 20),
          Text('Recent receipts',
              style: Theme.of(context).textTheme.titleLarge),
          ref.watch(retailReceipts(g)).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Receipts unavailable.'),
              data: (rows) => Column(children: [
                    if (rows.isEmpty)
                      const ListTile(title: Text('No sales recorded')),
                    for (final r in rows)
                      ExpansionTile(
                          title: Text(
                              '${_money(r.currency, r.totalMinor)} · ${r.method}'),
                          subtitle:
                              Text(DateFormat.MMMd().add_jm().format(r.at)),
                          children: [
                            SelectableText(r.id),
                            for (final l in r.lines)
                              ListTile(
                                  title: Text(l.item.label),
                                  subtitle: Text(
                                      '${l.quantity} × ${_money(r.currency, l.unitMinor)}'))
                          ])
                  ]))
        ]));
  }
}

class _SaleLine extends StatefulWidget {
  final RetailItem item;
  final BasketItem? line;
  final String currency;
  const _SaleLine(this.item, this.line, this.currency);
  @override
  State<_SaleLine> createState() => _SaleLineState();
}

class _SaleLineState extends State<_SaleLine> {
  late final count =
      TextEditingController(text: (widget.line?.quantity ?? 1).toString());
  late final price = TextEditingController(
      text: widget.line == null
          ? ''
          : (widget.line!.unitMinor / 100).toStringAsFixed(2));
  String? error;
  @override
  void dispose() {
    count.dispose();
    price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: Text(widget.item.label),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: count,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity')),
            TextField(
                controller: price,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: 'Unit price (${widget.currency.trim()})')),
            if (error != null) Text(error!)
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () {
                  final n = int.tryParse(count.text), v = price.text.trim();
                  final amount = double.tryParse(v);
                  if (n == null ||
                      n <= 0 ||
                      n > widget.item.stock ||
                      n > 1000 ||
                      amount == null ||
                      amount <= 0 ||
                      amount > 100000 ||
                      !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(v)) {
                    setState(
                        () => error = 'Enter a valid quantity and unit price.');
                    return;
                  }
                  Navigator.pop(context,
                      BasketItem(widget.item, n, (amount * 100).round()));
                },
                child: const Text('Add to basket'))
          ]);
}
