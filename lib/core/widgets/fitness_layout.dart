import 'package:flutter/material.dart';

const forest = Color(0xFF18362C);
const volt = Color(0xFFD6F666);
const chalk = Color(0xFFF4F5EE);
const compactWidth = 600.0;
const expandedWidth = 840.0;

Duration fitnessMotion(BuildContext context, [int milliseconds = 220]) =>
    Duration(
        milliseconds:
            MediaQuery.disableAnimationsOf(context) ? 0 : milliseconds);

class FitnessPhoto extends StatelessWidget {
  final int image;
  final String label;
  final double height;
  const FitnessPhoto(this.image, this.label, {super.key, this.height = 140});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(alignment: Alignment.bottomLeft, children: [
          Image.asset('assets/fitness/floor_$image.jpg',
              width: double.infinity,
              height: height,
              fit: BoxFit.cover,
              excludeFromSemantics: true),
          Container(
              width: double.infinity,
              color: forest.withValues(alpha: .88),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700))),
        ]),
      );
}

class WorkoutHero extends StatelessWidget {
  final String label;
  const WorkoutHero(this.label, {super.key});
  @override
  Widget build(BuildContext context) => HeroMode(
      enabled: !MediaQuery.disableAnimationsOf(context),
      child: Hero(
          tag: 'workout-photo',
          child: Material(
              type: MaterialType.transparency, child: FitnessPhoto(0, label))));
}

/// The same detail subtree survives rotation, preserving form drafts and focus.
class FitnessPanes extends StatelessWidget {
  final Widget contextPane;
  final Widget detail;
  final double availableWidth;
  const FitnessPanes(
      {super.key,
      required this.contextPane,
      required this.detail,
      required this.availableWidth});
  @override
  Widget build(BuildContext context) => Row(children: [
        if (availableWidth >= expandedWidth) ...[
          SizedBox(
              width: (availableWidth * .29).clamp(216.0, 344.0),
              child: contextPane),
          const VerticalDivider(width: 1),
        ],
        Expanded(key: const ValueKey('detail-pane'), child: detail),
      ]);
}
