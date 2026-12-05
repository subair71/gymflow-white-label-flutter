import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/providers/admin_providers.dart';
import '../../features/admin/presentation/screens/analytics_reports_screen.dart';
import '../../features/admin/presentation/screens/expenses_ledger_screen.dart';
import '../../features/admin/presentation/screens/staff_payroll_screen.dart';
import '../../features/growth/presentation/providers/growth_providers.dart';
import '../../features/growth/presentation/screens/events_ticketing_screen.dart';
import '../../features/growth/presentation/screens/online_presence_screen.dart';
import '../../features/growth/presentation/screens/trainers_pt_screen.dart';
import '../../features/members/domain/entities/member_entities.dart';
import '../../features/members/presentation/providers/member_providers.dart';
import '../../features/members/presentation/screens/enquiries_leads_screen.dart';
import '../../features/operations/presentation/providers/operations_providers.dart';
import '../../features/operations/presentation/screens/workout_schedule_screen.dart';
import 'workspace_design.dart';

const _screens = <String, (String, Widget)>{
  'schedule': ('Schedule', WorkoutScheduleScreen()),
  'leads': ('Enquiries', EnquiriesLeadsScreen()),
  'trainers': ('Trainers & PT', TrainersPtScreen()),
  'events': ('Events & tickets', EventsTicketingScreen()),
  'links': ('Public links', OnlinePresenceScreen()),
  'expenses': ('Expense ledger', ExpensesLedgerScreen()),
  'analytics': ('Analytics', AnalyticsReportsScreen()),
  'payroll': ('Staff & payroll', StaffPayrollScreen()),
};

class OperationsPreview extends StatelessWidget {
  const OperationsPreview({super.key, this.screen});
  final String? screen;
  @override
  Widget build(BuildContext context) {
    final page = _screens[screen];
    if (page == null) {
      return Scaffold(
          appBar: const WorkspaceHeader(
              title: 'Operations previews',
              group: 'Workspace',
              subtitle: 'Proposed screens with sample records'),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Card(
                child: Column(children: [
              for (final item in _screens.entries)
                ListTile(
                    title: Text(item.value.$1),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.push('/operations-preview/${item.key}'))
            ])),
          ]));
    }
    // Preview interactions own their state and never write sample records into a tenant.
    return ProviderScope(
        key: ValueKey(screen),
        overrides: [
          expensesProvider.overrideWith(() => ExpensesNotifier(preview: true)),
          staffProvider.overrideWith(() => StaffNotifier(preview: true)),
          trainersProvider.overrideWith(() => TrainersNotifier(preview: true)),
          leadsProvider.overrideWith(() => LeadsNotifier(preview: true)),
          leadStageFilterProvider.overrideWith((_) => LeadStage.all),
          selectedScheduleDayProvider.overrideWith((_) => 0),
          scheduleProvider.overrideWith(ScheduleNotifier.new),
        ],
        child: Column(children: [
          Expanded(child: page.$2),
          Material(
              child: SafeArea(
                  top: false,
                  child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Text('Design preview · Sample data',
                          style: Theme.of(context).textTheme.labelSmall))))
        ]));
  }
}
