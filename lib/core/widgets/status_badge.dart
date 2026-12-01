import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum BadgeTone { success, warning, error, neutral, brand }

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeTone tone;

  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (bg, fg) = switch (tone) {
      BadgeTone.success => (
          AppColors.successContainer,
          AppColors.onSuccessContainer
        ),
      BadgeTone.warning => (
          AppColors.warningContainer,
          AppColors.onWarningContainer
        ),
      BadgeTone.error => (AppColors.errorContainer, AppColors.onErrorContainer),
      BadgeTone.neutral => (
          cs.secondaryContainer,
          cs.onSecondaryContainer,
        ),
      BadgeTone.brand => (cs.primary, cs.onPrimary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
