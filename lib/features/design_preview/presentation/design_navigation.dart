import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../domain/design_screen.dart';

class DesignCompanionPane extends StatelessWidget {
  final DesignCompanion companion;
  const DesignCompanionPane(this.companion, {super.key});

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.all(18), children: [
        Text('FORTE ATHLETICS', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 10),
        Text(companion.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset('assets/fitness/floor_${companion.image}.jpg',
                height: 130, fit: BoxFit.cover, excludeFromSemantics: true)),
        const SizedBox(height: 12),
        for (final row in companion.rows)
          Card(
              color: row == companion.rows.first ? chalk : null,
              child: ListTile(title: Text(row.$1), subtitle: Text(row.$2))),
        const SizedBox(height: 18),
        const Text('THRISSUR MAIN'),
      ]);
}

class DesignNavigation extends StatelessWidget {
  final DesignScreen page;
  final bool vertical;
  const DesignNavigation(this.page, {super.key, required this.vertical});
  static const icons = {
    'Overview': Icons.dashboard_outlined,
    'Members': Icons.people_outline,
    'Check-in': Icons.qr_code_scanner,
    'Payments': Icons.receipt_long,
    'Account': Icons.person_outline,
    'Pass': Icons.badge_outlined,
    'Today': Icons.today,
    'Train': Icons.fitness_center,
    'Classes': Icons.calendar_month,
    'Me': Icons.person_outline
  };

  @override
  Widget build(BuildContext context) {
    final entries = page.navigation.entries.toList();
    if (entries.isEmpty) return const SizedBox.shrink();
    final items = [
      for (final e in entries)
        Semantics(
            selected: e.key == page.selected,
            button: true,
            child: InkWell(
                onTap: () => context.go('/designs/${e.value}'),
                child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icons[e.key],
                          color: vertical
                              ? (e.key == page.selected ? volt : Colors.white)
                              : forest),
                      Text(e.key,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: e.key == page.selected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: vertical ? Colors.white : forest)),
                    ]))))
    ];
    return vertical
        ? Material(
            color: forest,
            child: SizedBox(
                width: 82,
                child: SafeArea(
                    child: SingleChildScrollView(
                        child: Column(children: [
                  const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Text('GF',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 24,
                              color: volt))),
                  ...items
                ])))))
        : Material(
            color: chalk,
            child: SafeArea(
                top: false,
                child: Row(children: [
                  for (final item in items) Expanded(child: item)
                ])));
  }
}
