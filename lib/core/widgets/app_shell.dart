import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../config/tenant_brand_config.dart';
import '../router/workspace_session.dart';
import '../../features/members/presentation/screens/members_directory_screen.dart';
import 'fitness_layout.dart';

typedef GymDestination = ({String label, String path, IconData icon});
List<GymDestination> gymDestinations(String? role) {
  const account =
      (label: 'Account', path: '/account', icon: Icons.account_circle_outlined);
  const classes =
      (label: 'Classes', path: '/classes', icon: Icons.calendar_month_outlined);
  const members =
      (label: 'Members', path: '/members', icon: Icons.people_outline);
  if (role == 'member') {
    return [
      const (label: 'Pass', path: '/member-portal', icon: Icons.qr_code_2),
      const (label: 'Train', path: '/training', icon: Icons.fitness_center),
      classes,
      account
    ];
  }
  if (role == 'trainer') {
    return [
      members,
      (label: 'Coach', path: '/coaching', icon: Icons.fitness_center),
      classes,
      account
    ];
  }
  return [
    const (
      label: 'Overview',
      path: '/overview',
      icon: Icons.dashboard_outlined
    ),
    members,
    const (
      label: 'Check-in',
      path: '/check-in/scanner',
      icon: Icons.qr_code_scanner
    ),
    const (
      label: 'Payments',
      path: '/plans',
      icon: Icons.receipt_long_outlined
    ),
    classes
  ];
}

class AppShell extends ConsumerWidget {
  final String currentLocation;
  final Widget child;
  const AppShell(
      {super.key, required this.currentLocation, required this.child});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(workspaceSessionProvider.select((s) => s.role));
    final destinations = gymDestinations(role);
    final index = destinations.indexWhere((d) =>
        currentLocation == d.path ||
        (d.path == '/members' && currentLocation.startsWith('/members/')) ||
        (d.path == '/training' && currentLocation == '/rest'));
    final selected = index < 0 ? 0 : index;
    final width = MediaQuery.sizeOf(context).width;
    void go(int i) => context.go(destinations[i].path);
    final wide = width >= compactWidth;
    final showDirectory = currentLocation.startsWith('/members/') &&
        currentLocation != '/members/new';
    return Scaffold(
        body: SafeArea(
            child: Row(children: [
          if (wide)
            NavigationRail(
                backgroundColor: forest,
                labelType: NavigationRailLabelType.all,
                leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('GF',
                        style: TextStyle(
                            color: volt,
                            fontWeight: FontWeight.w900,
                            fontSize: 22))),
                selectedIconTheme: const IconThemeData(color: forest),
                unselectedIconTheme: const IconThemeData(color: Colors.white),
                selectedLabelTextStyle: const TextStyle(color: volt),
                unselectedLabelTextStyle: const TextStyle(color: Colors.white),
                indicatorColor: volt,
                selectedIndex: selected,
                onDestinationSelected: go,
                destinations: [
                  for (final d in destinations)
                    NavigationRailDestination(
                        icon: Icon(d.icon), label: Text(d.label))
                ]),
          Expanded(
              key: const ValueKey('workspace'),
              child: FitnessPanes(
                  availableWidth: width,
                  contextPane: showDirectory
                      ? const MembersDirectoryScreen()
                      : _WorkspaceContext(destinations: destinations),
                  detail: child)),
        ])),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: selected,
                onDestinationSelected: go,
                destinations: [
                    for (final d in destinations)
                      NavigationDestination(icon: Icon(d.icon), label: d.label)
                  ]));
  }
}

class _WorkspaceContext extends ConsumerWidget {
  final List<GymDestination> destinations;
  const _WorkspaceContext({required this.destinations});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gym = ref.watch(tenantBrandProvider);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(gym.gymName, style: Theme.of(context).textTheme.titleLarge),
      Text(gym.branchName),
      const SizedBox(height: 14),
      FitnessPhoto(destinations.first.path == '/member-portal' ? 0 : 1,
          'Training floor'),
      for (final d in destinations)
        ListTile(
            leading: Icon(d.icon),
            title: Text(d.label),
            onTap: () => context.go(d.path)),
      ListTile(
          title: const Text('Design collection'),
          leading: const Icon(Icons.view_quilt_outlined),
          onTap: () => context.push('/designs'))
    ]);
  }
}
