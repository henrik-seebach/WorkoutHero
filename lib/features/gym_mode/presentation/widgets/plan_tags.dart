import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/l10n.dart';
import '../../domain/workout_plan.dart';

/// Kleiner Tag-Chip für Trainingspläne.
class PlanTagChip extends StatelessWidget {
  final String label;
  final bool highlight;
  final bool bold;
  const PlanTagChip(this.label, {super.key, this.highlight = false, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final color = highlight ? AppColors.exampleBadge : AppColors.tag;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: highlight ? AppColors.exampleBadge.withValues(alpha: 0.15) : AppColors.tagBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Text(label,
          style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              letterSpacing: bold ? 1 : 0)),
    );
  }
}

/// Name, Anzahl Übungen und darunter die Tags (eine Zeile, horizontal scrollbar).
class PlanCardInfo extends StatelessWidget {
  final WorkoutPlan plan;
  final bool showMinHint;
  const PlanCardInfo({super.key, required this.plan, this.showMinHint = true});

  @override
  Widget build(BuildContext context) {
    final n = plan.exercises.length;
    final tooFew = showMinHint && n < 3;
    final hasChips = plan.isExample || plan.tags.isNotEmpty;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          plan.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              color: AppColors.text, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 3),
        Text(
          tooFew
              ? t('$n Übungen · mind. 3 nötig', '$n exercises · at least 3 needed')
              : t('$n Übungen', '$n exercises'),
          style: TextStyle(
              color: tooFew ? Colors.orangeAccent : AppColors.t54, fontSize: 12),
        ),
        if (hasChips) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 18,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                if (plan.isExample) ...[
                  PlanTagChip(t('BEISPIEL', 'EXAMPLE'), highlight: true, bold: true),
                  const SizedBox(width: 5),
                ],
                for (final tag in plan.tags) ...[
                  PlanTagChip(tag),
                  const SizedBox(width: 5),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
