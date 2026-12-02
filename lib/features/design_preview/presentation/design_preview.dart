import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/widgets/fitness_layout.dart';
import '../data/asset_design_catalogue.dart';
import 'design_navigation.dart';
import '../domain/design_screen.dart';

class DesignPreview extends ConsumerWidget {
  final String? id;
  const DesignPreview({this.id, super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(designScreensProvider).when(
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, __) => Scaffold(
            body: Center(
                child: TextButton(
                    onPressed: () => ref.invalidate(designScreensProvider),
                    child: const Text('Reload designs')))),
        data: (screens) {
          final current = screens.where((s) => s.id == id).firstOrNull;
          final width = MediaQuery.sizeOf(context).width;
          final index = ListView(padding: const EdgeInsets.all(12), children: [
            const FitnessPhoto(0, 'GymFlow · Design collection', height: 140),
            for (final g in screens.map((s) => s.chapter).toSet())
              ExpansionTile(
                  key: PageStorageKey(g),
                  title: Text(g),
                  initiallyExpanded: current?.chapter == g,
                  children: [
                    for (final s in screens.where((s) => s.chapter == g))
                      ListTile(
                          title: Text(s.title),
                          subtitle: Text(s.role),
                          selected: current?.id == s.id,
                          onTap: () => context.go('/designs/${s.id}'))
                  ])
          ]);
          return Scaffold(
              appBar: AppBar(
                  leading: IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => current != null
                          ? context.go('/designs')
                          : context.go('/account')),
                  title: const Text('Design preview'),
                  actions: [
                    TextButton(
                        onPressed: () => context.go('/account'),
                        child: const Text('Exit'))
                  ]),
              bottomNavigationBar: current != null && width < compactWidth
                  ? DesignNavigation(current, vertical: false)
                  : null,
              body: current == null
                  ? index
                  : Row(children: [
                      if (width >= compactWidth)
                        DesignNavigation(current, vertical: true),
                      Expanded(
                          child: FitnessPanes(
                              availableWidth: width,
                              contextPane:
                                  DesignCompanionPane(current.companion),
                              detail: ListView(
                                  key: ValueKey(current.id),
                                  padding: const EdgeInsets.all(18),
                                  children: [
                                    Text('${current.status} · Sample data',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium),
                                    Text(current.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineMedium),
                                    const SizedBox(height: 16),
                                    for (final block in current.blocks)
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: block.target == null
                                              ? DesignBlockView(block)
                                              : Semantics(
                                                  button: true,
                                                  child: InkWell(
                                                      onTap: () => context.go(
                                                          '/designs/${block.target}'),
                                                      child: DesignBlockView(
                                                          block)))),
                                    const Divider(),
                                    for (final next in current.related)
                                      ListTile(
                                          trailing:
                                              const Icon(Icons.chevron_right),
                                          title: Text(screens
                                              .firstWhere((s) => s.id == next)
                                              .title),
                                          onTap: () =>
                                              context.go('/designs/$next')),
                                  ])))
                    ]));
        });
  }
}

class DesignBlockView extends StatelessWidget {
  final DesignBlock block;
  const DesignBlockView(this.block, {super.key});
  @override
  Widget build(BuildContext context) {
    final DesignBlock(:kind, :label, :value) = block;
    final theme = Theme.of(context);
    switch (kind) {
      case 'photo':
        return FitnessPhoto(int.parse(label), value);
      case 'qr':
        return Center(
            child: QrImageView(
                data: 'GYMFLOW-STATIC-DESIGN-DEMO',
                backgroundColor: Colors.white,
                size: 144));
      case 'scan':
        return Container(
            height: 150,
            color: forest,
            child: const Icon(Icons.qr_code_scanner, size: 82, color: volt));
      case 'timer':
        return Container(
            height: 145,
            color: forest,
            child: Center(
                child: Text(label,
                    style:
                        theme.textTheme.displaySmall?.copyWith(color: volt))));
      case 'stat':
      case 'metric':
        return Card(
            color: forest,
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: theme.textTheme.headlineMedium
                              ?.copyWith(color: volt)),
                      Text(value, style: const TextStyle(color: Colors.white))
                    ])));
      case 'chips':
        return Wrap(spacing: 6, children: [
          for (final v in label.split(' / ')) Chip(label: Text(v))
        ]);
      case 'toggle':
        return SwitchListTile(
            title: Text(label), value: value == 'On', onChanged: null);
      case 'f':
        return InputDecorator(
            decoration: InputDecoration(labelText: label), child: Text(value));
      case 'bar':
        final m = RegExp(r'(\d+)/(\d+)').firstMatch(value);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$label   $value'),
          LinearProgressIndicator(
              value: m == null ? 0 : int.parse(m[1]!) / int.parse(m[2]!))
        ]);
      case 'chart':
        final values =
            value.split(',').map(double.tryParse).whereType<double>().toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.isEmpty ? 'Daily check-ins' : label),
          SizedBox(
              height: 74,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final v in values)
                  Expanded(
                      child: FractionallySizedBox(
                          heightFactor:
                              v / values.reduce((a, b) => a > b ? a : b),
                          child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              color: forest)))
              ]))
        ]);
      case 'load':
        return const LinearProgressIndicator();
      case 'color':
        return const Wrap(spacing: 12, children: [
          Text('Brand accent'),
          CircleAvatar(radius: 10, backgroundColor: forest),
          CircleAvatar(radius: 10, backgroundColor: volt)
        ]);
      case 'btn':
      case 'b':
      case 's':
      case 'offer':
        return Card(
            color: kind == 'b' || kind == 'btn' ? volt : chalk,
            child: Padding(
                padding: const EdgeInsets.all(13),
                child: Text([label, if (value.isNotEmpty) value].join(' · '),
                    style: const TextStyle(
                        color: forest, fontWeight: FontWeight.bold))));
      default:
        return ListTile(
            dense: true,
            title: Text(label),
            subtitle: value.isEmpty ? null : Text(value));
    }
  }
}
