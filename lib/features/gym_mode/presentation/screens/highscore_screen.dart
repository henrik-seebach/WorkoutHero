import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/exercise.dart';
import '../../domain/exercise_tracking_config.dart';
import '../../domain/highscore.dart';
import '../../domain/set_result.dart';
import '../../../../core/l10n.dart';

class HighscoreScreen extends StatelessWidget {
  final Exercise exercise;

  const HighscoreScreen({super.key, required this.exercise});

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  String _formatWeight(double w) =>
      w == w.roundToDouble() ? w.toStringAsFixed(0) : w.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final isDual =
        trackingConfigs[exercise]?.mode == TrackingMode.dualIndependent;
    final isBodyweight = exercise.equipmentType == EquipmentType.bodyweight;
    final timed = exercise.isTimed;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('${exercise.label} · Highscores'),
      ),
      body: FutureBuilder<List<HighscoreEntry>>(
        future: HighscoreService.getAllForExercise(exercise),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(t('Highscores konnten nicht geladen werden.', 'Highscores could not be loaded.'),
                  style: TextStyle(color: AppColors.t54)),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data!;
          if (entries.isEmpty) {
            return Center(
              child: Text(
                t('Noch keine Highscores.\nSchließ eine Übung ab, um zu starten.', 'No highscores yet.\nFinish an exercise to get started.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.t54),
              ),
            );
          }

          final allTimeBest = entries
              .map((e) => e.bestSetReps)
              .reduce((a, b) => a > b ? a : b);
          final allTimeTotal =
              entries.fold<int>(0, (sum, e) => sum + e.totalReps);
          final heaviest = entries.first.weight;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Übersicht
              Row(
                children: [
                  Expanded(
                    child: _SummaryTile(
                      label: isDual ? t('BESTER SATZ / ARM', 'BEST SET / ARM') : t('BESTER SATZ', 'BEST SET'),
                      value: timed ? formatSeconds(allTimeBest) : '$allTimeBest',
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryTile(
                      label: timed ? t('ZEIT GESAMT', 'TOTAL TIME') : t('REPS GESAMT', 'TOTAL REPS'),
                      value: timed ? formatSeconds(allTimeTotal) : '$allTimeTotal',
                      color: AppColors.cyan,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryTile(
                      label: isBodyweight ? t('MAX ZUSATZ', 'MAX EXTRA') : t('MAX GEWICHT', 'MAX WEIGHT'),
                      value: '${_formatWeight(heaviest)} kg',
                      color: const Color(0xFF8E2DE2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(t('PRO GEWICHT', 'PER WEIGHT'),
                  style: TextStyle(
                      color: AppColors.t38,
                      fontSize: 11,
                      letterSpacing: 1,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              for (final e in entries) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: e.bestSetReps == allTimeBest
                          ? Colors.amber.withValues(alpha: 0.5)
                          : AppColors.t12,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 64,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8E2DE2).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _formatWeight(e.weight),
                              style: TextStyle(
                                  color: AppColors.text,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text('kg',
                                style: TextStyle(
                                    color: AppColors.t54, fontSize: 10)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.emoji_events,
                                    color: Colors.amber, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  timed
                                      ? formatSeconds(e.bestSetReps)
                                      : t('${e.bestSetReps} Reps${isDual ? ' pro Arm' : ''}', '${e.bestSetReps} reps${isDual ? ' per arm' : ''}'),
                                  style: TextStyle(
                                      color: AppColors.text,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                ),
                                const SizedBox(width: 6),
                                Text(t('bester Satz', 'best set'),
                                    style: TextStyle(
                                        color: AppColors.t38, fontSize: 11)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t('${timed ? formatSeconds(e.totalReps) : '${e.totalReps} Reps'} insgesamt'
                              '${e.bestSetAt != null ? ' · Rekord am ${_formatDate(e.bestSetAt!)}' : ''}', '${timed ? formatSeconds(e.totalReps) : '${e.totalReps} reps'} in total' '${e.bestSetAt != null ? ' · record on ${_formatDate(e.bestSetAt!)}' : ''}'),
                              style: TextStyle(
                                  color: AppColors.t54, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryTile(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.t12),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.t38, fontSize: 9, letterSpacing: 0.8)),
        ],
      ),
    );
  }
}
