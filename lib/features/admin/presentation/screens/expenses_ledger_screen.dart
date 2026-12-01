import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/admin_providers.dart';

class ExpensesLedgerScreen extends ConsumerWidget {
  const ExpensesLedgerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final expenses = ref.watch(expensesProvider);
    final total = expenses.fold<int>(0, (sum, e) => sum + e.amount);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses & finance ledger'),
        actions: [
          TextButton.icon(
            onPressed: () => ref
                .read(expensesProvider.notifier)
                .addQuickExpense('Sanitizer & Floor Supplies', 1200),
            icon: const Icon(Icons.add),
            label: const Text('Add'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Monthly expenses total', style: tt.labelMedium),
                  const SizedBox(height: 4),
                  Text(
                    brand.formatMoney(total),
                    style: tt.displaySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < expenses.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    title: Text(expenses[i].title, style: tt.titleMedium),
                    subtitle: Text(
                      '${expenses[i].category} · ${expenses[i].date}',
                      style: tt.bodyMedium,
                    ),
                    trailing: StatusBadge(
                      label: brand.formatMoney(expenses[i].amount),
                      tone: BadgeTone.neutral,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
