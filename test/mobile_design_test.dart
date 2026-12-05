import 'package:gymflow_white_label/core/widgets/operations_preview.dart';
import 'package:gymflow_white_label/core/theme/app_theme.dart';
import 'package:gymflow_white_label/core/config/tenant_brand_config.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymflow_white_label/features/auth/presentation/screens/tenant_onboarding_screen.dart';
import 'package:gymflow_white_label/features/members/presentation/providers/member_providers.dart';
import 'package:gymflow_white_label/features/operations/presentation/providers/dashboard_revenue_provider.dart';
import 'package:gymflow_white_label/features/operations/presentation/providers/operations_providers.dart';
import 'package:gymflow_white_label/features/operations/presentation/providers/weekly_activity_provider.dart';
import 'package:gymflow_white_label/features/operations/presentation/screens/overview_screen.dart';

void main() {
  test('Weekly chart counts visits and distinct members per calendar day', () {
    final data = WeeklyActivity.fromRecords(DateTime(2026, 12, 5), [
      for (final id in ['a', 'a', 'b'])
        {'memberId': id, 'checkedInAt': '2026-12-05T09:00:00'},
      {'memberId': 'a', 'checkedInAt': '2026-11-28T09:00:00'},
    ]);
    expect(data.visits, [0, 0, 0, 0, 0, 0, 3]);
    expect(data.unique, [0, 0, 0, 0, 0, 0, 2]);
  });

  testWidgets('Proposed operations screens render within a mobile viewport',
      (tester) async {
    final loader = FontLoader('Open Sans');
    for (final weight in ['Regular', 'Semibold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/OpenSans-$weight.ttf'));
    }
    await loader.load();
    tester.view.physicalSize = const Size(390, 775);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final screen in [
      'schedule',
      'leads',
      'trainers',
      'events',
      'links',
      'expenses',
      'analytics',
      'payroll'
    ]) {
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
              theme: AppTheme.light(TenantBrandConfig.ultimateFitness),
              home: OperationsPreview(screen: screen))));
      await tester.pumpAndSettle();
      expect(find.text('Design preview · Sample data'), findsOneWidget,
          reason: screen);
      expect(tester.takeException(), isNull, reason: screen);
    }
  });
  testWidgets('Dashboard lays out on a narrow phone with empty branch data',
      (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(overrides: [
      firestoreMembersStreamProvider.overrideWith((_) => Stream.value([])),
      firestoreCheckInsStreamProvider.overrideWith((_) => Stream.value([])),
      dashboardRevenueProvider
          .overrideWith((_) => Stream.value(const DashboardRevenue(0, [], []))),
      weeklyActivityProvider.overrideWith(
          (_) => Stream.value(WeeklyActivity.fromRecords(DateTime.now(), []))),
    ], child: const MaterialApp(home: OverviewScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Branch overview'), findsOneWidget);
    expect(find.text('Unique members'), findsOneWidget);
    expect(find.text('Check in'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Gym registration validates and retains the first step',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(
        child: MaterialApp(home: TenantOnboardingScreen())));
    final button = find.text('Continue');
    await tester.scrollUntilVisible(button, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(button);
    await tester.pump();
    expect(find.text('Required'), findsWidgets);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Pulse Fitness');
    await tester.enterText(fields.at(1), 'pulse-fitness');
    await Scrollable.ensureVisible(tester.element(button), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Owner account'), findsOneWidget);
    final back = find.text('1   Gym & branch');
    await tester.ensureVisible(back);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('Pulse Fitness'), findsOneWidget);
  });
}
