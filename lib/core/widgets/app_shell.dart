import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../router/workspace_session.dart';
import 'workspace_design.dart';

class AppShell extends ConsumerWidget {
  const AppShell(
      {super.key, required this.currentLocation, required this.child});
  final String currentLocation;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(workspaceSessionProvider);
    if (!session.active || !['owner', 'staff'].contains(session.role)) {
      return child;
    }
    const tabs = [
      ('/overview', 'Home', Icons.home_outlined),
      ('/members', 'Members', Icons.group_outlined),
      ('/members/new', 'Add member', Icons.add),
      ('/notifications', 'Reminders', Icons.notifications_outlined),
      ('/account', 'Account', Icons.person_outline)
    ];
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
        body: child,
        bottomNavigationBar: Material(
            color: cs.surfaceContainerLowest,
            child: SafeArea(
                top: false,
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        border:
                            Border(top: BorderSide(color: cs.outlineVariant))),
                    child: Row(children: [
                      for (final tab in tabs)
                        Expanded(
                            child: Semantics(
                                button: true,
                                selected: currentLocation == tab.$1,
                                label: tab.$2,
                                excludeSemantics: true,
                                child: InkWell(
                                    onTap: () => tab.$1 == '/members/new'
                                        ? context.push(tab.$1)
                                        : context.go(tab.$1),
                                    child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 6),
                                        child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                  width: tab.$3 == Icons.add
                                                      ? 32
                                                      : 42,
                                                  height: 30,
                                                  decoration: BoxDecoration(
                                                      color: tab.$3 == Icons.add
                                                          ? crimson
                                                          : currentLocation ==
                                                                  tab.$1
                                                              ? cs
                                                                  .surfaceContainerLow
                                                              : Colors
                                                                  .transparent,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10)),
                                                  child: Icon(tab.$3,
                                                      size: 20,
                                                      color: tab.$3 == Icons.add
                                                          ? Colors.white
                                                          : currentLocation ==
                                                                  tab.$1
                                                              ? cs.primary
                                                              : cs.outline)),
                                              if (tab.$3 != Icons.add)
                                                Text(tab.$2,
                                                    style: TextStyle(
                                                        fontSize: 10,
                                                        color:
                                                            currentLocation ==
                                                                    tab.$1
                                                                ? cs.primary
                                                                : cs.outline)),
                                            ])))))
                    ])))));
  }
}
