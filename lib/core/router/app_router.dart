import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/screens/analytics_reports_screen.dart';
import '../../features/admin/presentation/screens/expenses_ledger_screen.dart';
import '../../features/admin/presentation/screens/gym_settings_screen.dart';
import '../../features/admin/presentation/screens/record_payment_screen.dart';
import '../../features/admin/presentation/screens/staff_payroll_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/tenant_onboarding_screen.dart';
import '../../features/growth/presentation/screens/events_ticketing_screen.dart';
import '../../features/growth/presentation/screens/membership_plans_screen.dart';
import '../../features/growth/presentation/screens/online_presence_screen.dart';
import '../../features/growth/presentation/screens/trainers_pt_screen.dart';
import '../../features/members/presentation/screens/add_edit_member_screen.dart';
import '../../features/members/presentation/screens/enquiries_leads_screen.dart';
import '../../features/members/presentation/screens/member_digital_pass_screen.dart';
import '../../features/members/presentation/screens/member_portal_screen.dart';
import '../../features/members/presentation/screens/member_profile_screen.dart';
import '../../features/members/presentation/screens/members_directory_screen.dart';
import '../../data/models/member_model.dart';
import '../../features/operations/presentation/screens/notifications_screen.dart';
import '../../features/operations/presentation/screens/overview_screen.dart';
import '../../features/operations/presentation/screens/qr_scanner_screen.dart';
import '../../features/operations/presentation/screens/workout_schedule_screen.dart';
import '../widgets/app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/overview',
    routes: [
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShell(
          currentLocation: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/overview',
            builder: (_, __) => const OverviewScreen(),
          ),
          GoRoute(
            path: '/members',
            builder: (_, __) => const MembersDirectoryScreen(),
          ),
          GoRoute(
            path: '/check-in/scanner',
            builder: (_, __) => const QrScannerScreen(),
          ),
          GoRoute(
            path: '/plans',
            builder: (_, __) => const MembershipPlansScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const TenantOnboardingScreen(),
      ),
      GoRoute(
        path: '/schedule',
        builder: (_, __) => const WorkoutScheduleScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/members/new',
        builder: (_, __) => const AddEditMemberScreen(),
      ),
      GoRoute(
        path: '/members/:id/edit',
        builder: (_, state) => AddEditMemberScreen(
          existing: state.extra is MemberModel ? state.extra as MemberModel : null,
        ),
      ),
      GoRoute(
        path: '/members/:id',
        builder: (_, state) => MemberProfileScreen(
          memberId: state.pathParameters['id'] ?? 'UF-1042',
        ),
      ),
      GoRoute(
        path: '/member/pass',
        builder: (_, __) => const MemberDigitalPassScreen(),
      ),
      GoRoute(
        path: '/digital-pass',
        builder: (_, __) => const MemberDigitalPassScreen(),
      ),
      GoRoute(
        path: '/member-portal',
        builder: (_, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          return MemberPortalScreen(
            memberName: extra['memberName'] as String? ?? 'Member',
            planName: extra['planName'] as String? ?? 'Monthly Standard',
            daysRemaining: extra['daysRemaining'] as int? ?? 24,
          );
        },
      ),
      GoRoute(
        path: '/payments/new',
        builder: (_, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          final qp = state.uri.queryParameters;
          return RecordPaymentScreen(
            memberId: extra['memberId'] as String? ?? qp['memberId'] ?? '',
            memberName:
                extra['memberName'] as String? ?? qp['memberName'] ?? '',
            memberPhone:
                extra['memberPhone'] as String? ?? qp['memberPhone'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/leads',
        builder: (_, __) => const EnquiriesLeadsScreen(),
      ),
      GoRoute(
        path: '/trainers',
        builder: (_, __) => const TrainersPtScreen(),
      ),
      GoRoute(
        path: '/events',
        builder: (_, __) => const EventsTicketingScreen(),
      ),
      GoRoute(
        path: '/online-presence',
        builder: (_, __) => const OnlinePresenceScreen(),
      ),
      GoRoute(
        path: '/finance/ledger',
        builder: (_, __) => const ExpensesLedgerScreen(),
      ),
      GoRoute(
        path: '/analytics',
        builder: (_, __) => const AnalyticsReportsScreen(),
      ),
      GoRoute(
        path: '/staff',
        builder: (_, __) => const StaffPayrollScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const GymSettingsScreen(),
      ),
    ],
  );
});
