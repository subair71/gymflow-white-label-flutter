import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum BadgeTone { success, warning, error, neutral, brand }

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeTone tone;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: fg.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
