import 'package:flutter/material.dart';
import 'package:gymflow_white_label/features/design_preview/domain/design_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymflow_white_label/core/widgets/fitness_layout.dart';
import 'package:gymflow_white_label/features/design_preview/data/asset_design_catalogue.dart';
import 'package:gymflow_white_label/features/design_preview/presentation/design_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<DesignScreen> screens;
  setUpAll(() async {
    screens = await AssetDesignCatalogue(rootBundle).load();
  });
  test('all 91 atlas screens load and cross-links resolve', () async {
    final ids = screens.map((s) => s.id).toSet();
    expect(screens, hasLength(91));
    expect(ids, hasLength(91));
    for (final s in screens) {
      expect(s.related.every(ids.contains), isTrue, reason: s.id);
      expect(
          s.blocks.map((v) => v.target).whereType<String>().every(ids.contains),
          isTrue,
          reason: s.id);
      expect(s.navigation.values.every(ids.contains), isTrue, reason: s.id);
      expect(s.companion.rows, isNotEmpty, reason: s.id);
    }
  });
  testWidgets('adaptive detail retains a draft through resize', (tester) async {
    Future<void> present(double w) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: FitnessPanes(
                  availableWidth: w,
                  contextPane: const Text('Directory'),
                  detail: const TextField()))));
    }

    await present(390);
    await tester.enterText(find.byType(TextField), 'draft');
    await present(960);
    expect(find.text('Directory'), findsOneWidget);
    expect(find.text('draft'), findsOneWidget);
    await present(390);
    expect(find.text('Directory'), findsNothing);
    expect(find.text('draft'), findsOneWidget);
  });
  testWidgets('phone and tablet render a training screen without overflow',
      (tester) async {
    for (final width in [390.0, 1024.0]) {
      await tester.binding.setSurfaceSize(Size(width, 800));
      await tester.pumpWidget(ProviderScope(overrides: [
        designScreensProvider.overrideWith((ref) async => screens)
      ], child: const MaterialApp(home: DesignPreview(id: 'today'))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Proposed · Sample data'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.binding.setSurfaceSize(null);
  });
  testWidgets(
      'every atlas page lays out on compact, medium and expanded windows',
      (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [360.0, 720.0, 1024.0]) {
      await tester.binding.setSurfaceSize(Size(width, 800));
      for (final screen in screens) {
        await tester.pumpWidget(ProviderScope(overrides: [
          designScreensProvider.overrideWith((ref) async => screens)
        ], child: MaterialApp(home: DesignPreview(id: screen.id))));
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: '${screen.id} at ${width}dp');
      }
    }
  });
}
