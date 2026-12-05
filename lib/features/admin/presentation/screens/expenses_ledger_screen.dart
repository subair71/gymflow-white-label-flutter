import '../../../../core/widgets/workspace_design.dart';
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
      appBar: const WorkspaceHeader(
        title: 'Expense ledger',
        group: 'Branch & billing',
        subtitle: 'Branch accounts',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SummaryPanel(
              label: 'Branch expenses',
              value: brand.formatMoney(total),
              detail: '${expenses.length} ledger entries'),
          const SizedBox(height: 18),
          Text('Expense entries', style: tt.titleLarge),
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
          const SizedBox(height: 18),
          FilledButton(
              onPressed: () => ref
                  .read(expensesProvider.notifier)
                  .addQuickExpense('Cleaning supplies', 1200),
              child: const Text('Add expense')),
        ],
      ),
    );
  }
}
