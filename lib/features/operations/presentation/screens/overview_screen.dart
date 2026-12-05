import '../providers/operations_providers.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/workspace_design.dart';
import '../../../../data/models/member_model.dart';
import '../../../members/presentation/providers/member_providers.dart';
import '../providers/dashboard_revenue_provider.dart';
import '../providers/weekly_activity_provider.dart';

class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final members = ref.watch(firestoreMembersStreamProvider);
    final revenue = ref.watch(dashboardRevenueProvider);
    final activity = ref.watch(weeklyActivityProvider);
    final today = DateTime.now();
    final style = Theme.of(context).textTheme;
    return Scaffold(
        body: ListView(padding: EdgeInsets.zero, children: [
      Stack(children: [
        Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 170 + MediaQuery.paddingOf(context).top,
            child: const DecoratedBox(
                decoration: BoxDecoration(gradient: heroGradient))),
        SafeArea(
            bottom: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.double_arrow_rounded,
                            color: Colors.white, size: 19),
                        const Text(' GymFlow',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        const Spacer(),
                        Flexible(
                            child: DecoratedBox(
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(9)),
                                child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 5, horizontal: 8),
                                    child: Text(brand.branchName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF361014)))))),
                        IconButton(
                            onPressed: () => context.push('/account'),
                            tooltip: 'Your workspaces',
                            icon: const Icon(Icons.account_circle_outlined,
                                color: Color(0xFF8D111C))),
                      ]),
                      const SizedBox(height: 12),
                      const Text('Branch overview',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 29,
                              shadows: [
                                Shadow(color: Color(0x55490000), blurRadius: 3)
                              ])),
                      const SizedBox(height: 20),
                      Card(
                          child: IntrinsicHeight(
                              child: Row(children: [
                        Expanded(
                            child: _Metric(
                                'Active members',
                                members.when(
                                    data: (list) => list
                                        .where((m) => m.isAccessAllowed)
                                        .length
                                        .toString(),
                                    error: (_, __) => '—',
                                    loading: () => '…'),
                                'Current roster',
                                () => context.go('/members'))),
                        const VerticalDivider(
                            indent: 15, endIndent: 15, width: 1),
                        Expanded(
                            child: _Metric(
                                'Collected',
                                revenue.when(
                                    data: (r) => NumberFormat.currency(
                                            symbol: brand.currencySymbol,
                                            locale: brand.localeCode,
                                            decimalDigits: 0)
                                        .format(r.monthTotal),
                                    error: (_, __) => '—',
                                    loading: () => '…'),
                                '${DateFormat.MMMM().format(today)} to date',
                                () => context.push('/plans'))),
                      ]))),
                    ]))),
      ]),
      Padding(
          padding: const EdgeInsets.all(17),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Card(
                child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 12,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text('Gym activity', style: style.titleLarge),
                                Text(
                                    '${DateFormat.MMMd().format(DateTime(today.year, today.month, today.day - 6))} – ${DateFormat.MMMd().format(today)}',
                                    style: style.labelSmall),
                              ]),
                          const SizedBox(height: 10),
                          const Wrap(spacing: 14, runSpacing: 4, children: [
                            _Legend('Visits', crimson),
                            _Legend('Unique members', Color(0xFF434343))
                          ]),
                          const SizedBox(height: 14),
                          activity.when(
                              data: (a) => ActivityChart(activity: a),
                              loading: () => const SizedBox(
                                  height: 115,
                                  child: Center(
                                      child: CircularProgressIndicator())),
                              error: (_, __) => const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text('Unable to load activity.'))),
                        ]))),
            const SizedBox(height: 14),
            _CheckInForm(
                key: ValueKey(brand.tenantId),
                members: members.valueOrNull ?? const []),
            const SizedBox(height: 16),
            Card(
                child: ExpansionTile(
                    title: const Text('Recent check-ins'),
                    children: [
                  ref.watch(firestoreCheckInsStreamProvider).when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) =>
                          const Text('Unable to load attendance.'),
                      data: (records) => Column(children: [
                            if (records.isEmpty)
                              const ListTile(
                                  title: Text('No attendance recorded.')),
                            for (final r in records)
                              ListTile(
                                  title: Text(r.memberName),
                                  subtitle: Text(r.planName),
                                  trailing: Text(r.timeLabel),
                                  onTap: () =>
                                      context.push('/members/${r.memberId}')),
                          ])),
                ])),
          ])),
    ]));
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.caption, this.open);
  final String label, value, caption;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: open,
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 10),
            FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style: Theme.of(context).textTheme.displaySmall)),
            const SizedBox(height: 7),
            Text(caption, style: Theme.of(context).textTheme.labelSmall),
          ])));
}

class _CheckInForm extends StatefulWidget {
  const _CheckInForm({super.key, required this.members});
  final List<MemberModel> members;
  @override
  State<_CheckInForm> createState() => _CheckInFormState();
}

class _CheckInFormState extends State<_CheckInForm> {
  String? id;
  bool manual = true;
  @override
  Widget build(BuildContext context) {
    final roster = widget.members.where((m) => m.isAccessAllowed);
    final selected = roster.any((m) => m.id == id) ? id : null;
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Member check-in',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(
                        flex: 3,
                        child: InputDecorator(
                            decoration:
                                const InputDecoration(labelText: 'Member'),
                            child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                    isExpanded: true,
                                    isDense: true,
                                    value: selected,
                                    hint: const Text('Select member',
                                        overflow: TextOverflow.ellipsis),
                                    onChanged: manual
                                        ? (value) => setState(() => id = value)
                                        : null,
                                    items: [
                                  for (final m in roster)
                                    DropdownMenuItem(
                                        value: m.id,
                                        child: Text(m.fullName,
                                            overflow: TextOverflow.ellipsis))
                                ])))),
                    const SizedBox(width: 8),
                    Expanded(
                        flex: 2,
                        child: InputDecorator(
                            decoration:
                                const InputDecoration(labelText: 'Method'),
                            child: DropdownButtonHideUnderline(
                                child: DropdownButton<bool>(
                                    isDense: true,
                                    isExpanded: true,
                                    value: manual,
                                    items: const [
                                      DropdownMenuItem(
                                          value: true, child: Text('Manual')),
                                      DropdownMenuItem(
                                          value: false, child: Text('QR'))
                                    ],
                                    onChanged: (v) =>
                                        setState(() => manual = v!))))),
                  ]),
                  const SizedBox(height: 15),
                  FilledButton(
                      onPressed: () => context.push(Uri(
                              path: '/check-in/scanner',
                              queryParameters: manual
                                  ? {
                                      'method': 'manual',
                                      if (selected != null) 'id': selected
                                    }
                                  : {})
                          .toString()),
                      child: const Text('Check in')),
                ])));
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.label, this.color);
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11)),
      ]);
}

class ActivityChart extends StatelessWidget {
  const ActivityChart({super.key, required this.activity});
  final WeeklyActivity activity;
  @override
  Widget build(BuildContext context) {
    final peak = math.max(2, ((activity.visits.reduce(math.max) + 1) ~/ 2) * 2);
    final text = Theme.of(context).textTheme.labelSmall;
    return Semantics(
        label: [
          for (var i = 0; i < 7; i++)
            '${DateFormat.E().format(activity.days[i])} ${activity.visits[i]} visits, ${activity.unique[i]} unique members'
        ].join('. '),
        child: Column(children: [
          Row(children: [
            Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final v in [peak, peak ~/ 2, 0])
                    SizedBox(height: 32, child: Text('$v', style: text))
                ]),
            const SizedBox(width: 6),
            Expanded(
                child: SizedBox(
                    height: 96,
                    child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 420),
                        builder: (context, t, _) => CustomPaint(
                            painter: _ActivityPainter(
                                activity,
                                peak,
                                t,
                                Theme.of(context)
                                    .colorScheme
                                    .outlineVariant)))))
          ]),
          Padding(
              padding: const EdgeInsets.only(left: 22, top: 6),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final d in activity.days)
                      Flexible(
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child:
                                  Text(DateFormat.E().format(d), style: text)))
                  ])),
        ]));
  }
}

class _ActivityPainter extends CustomPainter {
  const _ActivityPainter(this.data, this.peak, this.t, this.grid);
  final WeeklyActivity data;
  final int peak;
  final double t;
  final Color grid;
  @override
  void paint(Canvas canvas, Size size) {
    for (final y in [3.0, size.height / 2, size.height - 3]) {
      canvas.drawLine(
          Offset(0, y), Offset(size.width, y), Paint()..color = grid);
    }
    void line(List<int> values, Color color) {
      Offset point(int i) => Offset(3 + (size.width - 6) * i / 6,
          size.height - 3 - (size.height - 6) * values[i] / peak * t);
      final path = Path()..moveTo(point(0).dx, point(0).dy);
      for (var i = 1; i < 7; i++) {
        final a = point(i - 1), b = point(i), mid = (a.dx + b.dx) / 2;
        path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
      canvas.drawCircle(point(6), 3, Paint()..color = color);
    }

    line(data.visits, crimson);
    line(data.unique, const Color(0xFF616161));
  }

  @override
  bool shouldRepaint(_ActivityPainter old) =>
      data != old.data || peak != old.peak || t != old.t || grid != old.grid;
}
