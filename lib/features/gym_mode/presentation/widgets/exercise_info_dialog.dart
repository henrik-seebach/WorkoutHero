import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/exercise.dart';
import '../../domain/exercise_info.dart';
import '../../domain/exercise_tracking_config.dart';
import 'exercise_demo_image.dart';
import '../../../../core/l10n.dart';

/// Erklärung einer Übung – nutzbar vor und während der Übung.
void showExerciseInfoDialog(BuildContext context, Exercise exercise) {
  final info = infoFor(exercise);
  final cfg = trackingConfigs[exercise];

  Widget label(String t) => Text(t,
      style: TextStyle(
          color: AppColors.t38,
          fontSize: 11,
          letterSpacing: 1,
          fontWeight: FontWeight.bold));

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      title: Text(exercise.label,
          style: TextStyle(color: AppColors.text, fontSize: 18)),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ExerciseDemoImage(
                imagePaths: info.demoImages.isNotEmpty ? info.demoImages : demoImagesFor(exercise)),
            const SizedBox(height: 16),
            label(t('AUSFÜHRUNG', 'HOW TO')),
            const SizedBox(height: 4),
            Text(info.howTo, style: TextStyle(color: AppColors.t70)),
            if (info.equipmentNote != null) ...[
              const SizedBox(height: 14),
              label('EQUIPMENT'),
              const SizedBox(height: 4),
              Text(info.equipmentNote!,
                  style: TextStyle(color: AppColors.t70)),
            ],
            const SizedBox(height: 14),
            label(t('KAMERA & POSITIONIERUNG', 'CAMERA & POSITIONING')),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (exercise.isTimed)
                  _Chip(
                      icon: Icons.timer_outlined,
                      text: t('Zeitübung mit Timer', 'Timed exercise'),
                      color: AppColors.cyan)
                else if (cfg == null)
                  _Chip(
                      icon: Icons.edit_note,
                      text: t('Reps manuell eintragen', 'Enter reps manually'),
                      color: Colors.orange)
                else ...[
                  _Chip(
                    icon: cfg.view == CameraView.side
                        ? Icons.switch_left
                        : Icons.person_outline,
                    text: cfg.view == CameraView.side ? t('Seitlich', 'Side view') : t('Frontal', 'Front view'),
                    color: AppColors.cyan,
                  ),
                  if (cfg.mode == TrackingMode.dualIndependent)
                    _Chip(
                        icon: Icons.call_split,
                        text: t('Seiten einzeln gezählt', 'Sides counted separately'),
                        color: Color(0xFFB57BFF)),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(info.positioningTip,
                style: TextStyle(color: AppColors.t70)),
            const SizedBox(height: 14),
            Text(
              t('Tipp: Falsch gezählt? Nach der Übung kannst du jeden Satz antippen und die Reps korrigieren.', 'Tip: Miscounted? After the exercise you can tap any set and correct the reps.'),
              style: TextStyle(color: AppColors.t38, fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(t('Schließen', 'Close')),
        ),
      ],
    ),
  );
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _Chip({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(text,
              style: TextStyle(
                  color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
