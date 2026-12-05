import 'package:flutter/material.dart';

const crimson = Color(0xFFBE1523);
const heroGradient = LinearGradient(
  colors: [
    Color(0xFF8D111C),
    Color(0xFFAF1922),
    Color(0xFFCC3034),
    Color(0xFFFFE7E5),
    Colors.white
  ],
  stops: [0, .43, .58, .76, 1],
);
const collectionGradient =
    LinearGradient(colors: [Color(0xFF2A2A2A), Color(0xFF8E2624)]);

class WorkspaceHeader extends StatelessWidget implements PreferredSizeWidget {
  const WorkspaceHeader(
      {super.key,
      required this.title,
      required this.group,
      required this.subtitle,
      this.actions});
  final String title, group, subtitle;
  final List<Widget>? actions;
  @override
  Size get preferredSize => const Size.fromHeight(108);
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppBar(
      toolbarHeight: 38,
      titleSpacing: 18,
      leadingWidth: 40,
      title: Text('GymFlow   /   $group',
          style: Theme.of(context).textTheme.labelMedium),
      actions: actions,
      flexibleSpace: DecoratedBox(
          decoration: BoxDecoration(
              gradient: LinearGradient(
        colors: dark
            ? const [Color(0xFF352326), Color(0xFF202020)]
            : const [Color(0xFFFFF1EF), Color(0xFFFFFAFA), Colors.white],
      ))),
      bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontSize: 27, fontWeight: FontWeight.bold))),
            Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 18, 8),
                child: Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall)),
            const SizedBox(
                height: 2,
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                  Color(0xFFB91623),
                  Color(0xFFE99794),
                  Colors.transparent
                ])))),
          ])),
    );
  }
}

class SummaryPanel extends StatelessWidget {
  const SummaryPanel(
      {super.key,
      required this.label,
      required this.value,
      required this.detail});
  final String label, value, detail;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            gradient: collectionGradient,
            borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(),
              style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Text(value,
              style: const TextStyle(
                  fontSize: 32,
                  color: Colors.white,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(detail, style: const TextStyle(color: Colors.white)),
        ]),
      );
}
