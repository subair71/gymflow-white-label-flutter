import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/admin_providers.dart';

class StaffPayrollScreen extends ConsumerWidget {
  const StaffPayrollScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final staff = ref.watch(staffProvider);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Staff permissions & payroll')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                for (var i = 0; i < staff.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    title: Row(
                      children: [
                        Text(staff[i].name, style: tt.titleMedium),
                        const SizedBox(width: 8),
                        StatusBadge(
                          label: staff[i].roleLabel,
                          tone: BadgeTone.neutral,
                        ),
                      ],
                    ),
                    subtitle: Text(
                      staff[i].monthlySalary == 0
                          ? staff[i].permissions
                          : '${staff[i].permissions} · ${brand.formatMoney(staff[i].monthlySalary)}/mo',
                    ),
                    trailing: staff[i].paidThisMonth
                        ? const StatusBadge(
                            label: 'Paid',
                            tone: BadgeTone.success,
                          )
                        : OutlinedButton(
                            onPressed: () => ref
                                .read(staffProvider.notifier)
                                .markPaid(staff[i].id),
                            child: const Text('Mark paid'),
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
