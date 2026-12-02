import '../../features/branches/presentation/team_screen.dart';
import '../../features/facilities/presentation/work_orders_screen.dart';
import '../../features/families/presentation/family_screen.dart';
import '../../features/challenges/presentation/challenge_screen.dart';
import 'workspace_companion.dart';
import '../../features/branches/presentation/branches_screen.dart';
import '../../features/insights/presentation/activity_screen.dart';
import '../../features/member_services/presentation/membership_pause_screen.dart';
import '../../features/retail/presentation/retail_screen.dart';
import '../../features/front_desk/presentation/desk_screen.dart';
import '../../features/personal_training/presentation/pt_screen.dart';
import '../../features/member_services/presentation/member_services_screen.dart';
import '../../features/training/presentation/workout_screen.dart';
import '../../features/operations/presentation/screens/occupancy_screen.dart';
import '../../features/memberships/presentation/manage_plans.dart';
import '../../features/insights/presentation/gym_report_screen.dart';
import '../../features/coaching/presentation/coaching_screen.dart';
import '../../features/facilities/presentation/facilities_screen.dart';
import '../../features/design_preview/presentation/design_preview.dart';
import '../../features/training/presentation/training_screen.dart';
import '../../features/classes/presentation/class_schedule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'workspace_session.dart';
import '../../features/auth/presentation/screens/workspace_account.dart';
import '../../features/admin/presentation/screens/analytics_reports_screen.dart';
import '../../features/admin/presentation/screens/expenses_ledger_screen.dart';
import '../../features/admin/presentation/screens/gym_settings_screen.dart';
import '../../features/admin/presentation/screens/record_payment_screen.dart';
import '../../features/admin/presentation/screens/staff_payroll_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/subscription_paywall_screen.dart';
import '../../features/auth/presentation/screens/tenant_onboarding_screen.dart';
import '../../features/growth/presentation/screens/events_ticketing_screen.dart';
import '../../features/growth/presentation/screens/membership_plans_screen.dart';
import '../../features/growth/presentation/screens/online_presence_screen.dart';
import '../../features/growth/presentation/screens/trainers_pt_screen.dart';
import '../../features/members/presentation/screens/add_edit_member_screen.dart';
import '../../features/members/presentation/screens/member_digital_pass_screen.dart';

import '../../features/members/presentation/screens/member_profile_screen.dart';
import '../../features/members/presentation/screens/members_directory_screen.dart';
import '../../features/operations/presentation/screens/notifications_screen.dart';
import '../../features/operations/presentation/screens/overview_screen.dart';
import '../../features/operations/presentation/screens/qr_scanner_screen.dart';
import '../../features/operations/presentation/screens/workout_schedule_screen.dart';
import '../widgets/app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.read(workspaceSessionProvider);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/overview',
    refreshListenable: session,
    redirect: (_, state) => session.redirect(state.uri.path),
    routes: [
      GoRoute(
          path: '/loading',
          builder: (_, __) =>
              const Scaffold(body: Center(child: CircularProgressIndicator()))),
      GoRoute(
          path: '/entry-kiosk',
          builder: (_, __) => const QrScannerScreen(kiosk: true)),
      GoRoute(path: '/branches', builder: (_, __) => const BranchesScreen()),
      GoRoute(path: '/account', builder: (_, __) => const WorkspaceAccount()),
      GoRoute(path: '/join', builder: (_, __) => const GymInvitationScreen()),
      GoRoute(
          path: '/invite',
          builder: (_, s) => GymInvitationScreen(
              issue: true, memberId: s.uri.queryParameters['memberId'])),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const TenantOnboardingScreen(),
      ),
      GoRoute(
        path: '/subscribe',
        builder: (_, __) =>
            SubscriptionPaywallScreen(key: ValueKey(session.tenantId)),
      ),
      GoRoute(path: '/designs', builder: (_, __) => const DesignPreview()),
      GoRoute(
          path: '/designs/:id',
          builder: (_, s) => DesignPreview(id: s.pathParameters['id'])),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShell(
          key: ValueKey(session.tenantId),
          companion: WorkspaceCompanion(state.uri.path, session.role ?? ''),
          currentLocation: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(
              path: '/personal-training',
              builder: (_, s) =>
                  PtScreen(member: s.uri.queryParameters['member'])),
          GoRoute(path: '/retail', builder: (_, __) => const RetailScreen()),
          GoRoute(
              path: '/activity-log',
              builder: (_, __) => const ActivityScreen()),
          GoRoute(
              path: '/membership-pause/:id',
              builder: (_, s) =>
                  MembershipPauseScreen(s.pathParameters['id']!)),
          GoRoute(
              path: '/challenge', builder: (_, __) => const ChallengeScreen()),
          GoRoute(
              path: '/families/:payer',
              builder: (_, s) => FamilyScreen(s.pathParameters['payer']!)),
          GoRoute(
              path: '/maintenance',
              builder: (_, __) => const WorkOrdersScreen()),
          GoRoute(path: '/team-access', builder: (_, __) => const TeamScreen()),
          GoRoute(path: '/workout', builder: (_, __) => const WorkoutScreen()),
          GoRoute(
              path: '/occupancy', builder: (_, __) => const OccupancyScreen()),
          GoRoute(
              path: '/membership-plans',
              builder: (_, __) => const ManagePlans()),
          GoRoute(
              path: '/agreements',
              builder: (_, s) => MemberServicesScreen(
                  member: s.uri.queryParameters['member'])),
          GoRoute(
            path: '/member-portal',
            builder: (_, __) => const MemberDigitalPassScreen(),
          ),
          GoRoute(
            path: '/members/new',
            builder: (_, __) => const AddEditMemberScreen(),
          ),
          GoRoute(
            path: '/members/:id',
            builder: (_, state) => MemberProfileScreen(
              memberId: state.pathParameters['id'] ?? '',
            ),
          ),
          GoRoute(
              path: '/coaching', builder: (_, __) => const CoachingScreen()),
          GoRoute(
              path: '/coaching/:member',
              builder: (_, s) =>
                  CoachingScreen(member: s.pathParameters['member'])),
          GoRoute(
              path: '/performance',
              builder: (_, __) => const GymReportScreen()),
          GoRoute(
              path: '/facilities',
              builder: (_, __) => const FacilitiesScreen()),
          GoRoute(
              path: '/training', builder: (_, __) => const TrainingScreen()),
          GoRoute(path: '/rest', builder: (_, __) => const RestTimerScreen()),
          GoRoute(path: '/classes', builder: (_, __) => const ClassSchedule()),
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
        path: '/schedule',
        builder: (_, __) => const WorkoutScheduleScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/member/pass',
        builder: (_, s) =>
            MemberDigitalPassScreen(memberId: s.uri.queryParameters['id']),
      ),
      GoRoute(
        path: '/payments/new',
        builder: (_, state) {
          final qp = state.uri.queryParameters;
          return RecordPaymentScreen(
            memberId: qp['memberId'] ?? '',
            memberName: qp['memberName'] ?? 'Member',
            memberPhone: qp['memberPhone'] ?? '',
          );
        },
      ),
      GoRoute(
          path: '/guests', builder: (_, __) => const DeskScreen(guests: true)),
      GoRoute(
        path: '/leads',
        builder: (_, __) => const DeskScreen(),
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
  ref.onDispose(router.dispose);
  return router;
});
