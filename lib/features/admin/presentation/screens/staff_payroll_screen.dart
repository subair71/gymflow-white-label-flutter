import '../../../../core/widgets/workspace_design.dart';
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
      appBar: const WorkspaceHeader(
          title: 'Staff & payroll',
          group: 'Branch & billing',
          subtitle: 'Roles and monthly payroll'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SummaryPanel(
              label: 'Awaiting payout',
              value: '${staff.where((s) => !s.paidThisMonth).length} staff',
              detail: 'Monthly payroll'),
          const SizedBox(height: 18),
          Text('Due now', style: tt.titleLarge),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < staff.length; i++)
                  if (!staff[i].paidThisMonth) ...[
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
          const SizedBox(height: 18),
          Text('Paid this month', style: tt.titleLarge),
          const SizedBox(height: 10),
          Card(
              child: Column(children: [
            for (final s in staff.where((s) => s.paidThisMonth))
              ListTile(
                  title: Text(s.name),
                  subtitle: Text(s.roleLabel),
                  trailing: const Text('Paid'))
          ])),
        ],
      ),
    );
  }
}
