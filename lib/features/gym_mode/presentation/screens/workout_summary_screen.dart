import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/workout_config.dart';
import '../../domain/set_result.dart';
import '../../domain/weight_advisor.dart';
import '../../domain/highscore.dart';
import '../../domain/workout_session.dart';
import '../../domain/workout_history.dart';
import '../../domain/exercise_tracking_config.dart';
import '../../domain/xp_service.dart';
import '../../domain/level_up_notifier.dart';
import 'plan_progress_screen.dart';
import 'plan_summary_screen.dart';
import '../../../../core/l10n.dart';

class WorkoutSummaryScreen extends StatefulWidget {
  final WorkoutConfig config;
  final List<SetResult> completedSets;
  final Duration totalElapsed;
  final WorkoutSession? session;

  const WorkoutSummaryScreen({
    super.key,
    required this.config,
    required this.completedSets,
    required this.totalElapsed,
    this.session,
  });

  @override
  State<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends State<WorkoutSummaryScreen> {
  /// Bearbeitbare Kopie der Sätze. Gespeichert wird erst beim Verlassen,
  /// damit Korrekturen in XP, Highscore, Historie und Kalorien einfließen.
  late List<SetResult> _sets;
  int? _previousBest; // bisheriger bester Satz bei diesem Gewicht
  bool _bestLoaded = false;
  bool _committed = false;
  bool _committing = false;

  bool get _isDual =>
      trackingConfigs[widget.config.exercise]?.mode ==
      TrackingMode.dualIndependent;

  int get _totalReps =>
      _sets.fold<int>(0, (sum, s) => sum + s.leftReps + s.rightReps);

  bool get _isTimed => widget.config.exercise.isTimed;

  // Zeitübung: _totalReps sind Sekunden → 1 XP pro 5 s
  int get _earnedXp => 10 + (_isTimed ? _totalReps ~/ 5 : _totalReps ~/ 2);

  int get _bestSet => _sets.isEmpty
      ? 0
      : _sets
          .map((s) => HighscoreService.repsOfSet(widget.config.exercise, s))
          .reduce((a, b) => a > b ? a : b);

  bool get _isNewRecord =>
      _bestLoaded && _bestSet > 0 && (_previousBest == null || _bestSet > _previousBest!);

  @override
  void initState() {
    super.initState();
    _sets = List.of(widget.completedSets);
    _loadPreviousBest();
  }

  Future<void> _loadPreviousBest() async {
    try {
      final all =
          await HighscoreService.getAllForExercise(widget.config.exercise);
      final match = all.where((e) => e.weight == widget.config.weightKg);
      _previousBest = match.isEmpty ? null : match.first.bestSetReps;
    } catch (e) {
      debugPrint('Highscore laden fehlgeschlagen: $e');
    }
    if (mounted) setState(() => _bestLoaded = true);
  }

  /// Speichert alles einmalig: Session, Historie (Einzelübung), XP, Highscore.
  Future<void> _commit() async {
    if (_committed || _committing) return;
    _committing = true;
    final exercise = widget.config.exercise;

    widget.session?.results[exercise] = List.of(_sets);
    widget.session?.earnedXp[exercise] = _earnedXp;

    if (widget.session == null) {
      try {
        await WorkoutHistoryService.add(WorkoutHistoryEntry(
          date: DateTime.now(),
          results: {exercise: _sets},
          targetReps: {exercise: widget.config.targetReps},
        ));
      } catch (e, st) {
        debugPrint('FEHLER beim Speichern der Historie: $e\n$st');
      }
    }

    try {
      final result = await XpService.addXp(_earnedXp);
      if (result.leveledUp) LevelUpNotifier.trigger(result.newLevel);
    } catch (e, st) {
      debugPrint('FEHLER beim Speichern der XP: $e\n$st');
    }

    try {
      await HighscoreService.recordResult(
          exercise, widget.config.weightKg, _sets);
    } catch (e, st) {
      debugPrint('FEHLER beim Speichern des Highscores: $e\n$st');
    }

    _committed = true;
    _committing = false;
  }

  /// Erst speichern, dann navigieren.
  Future<void> _leave(void Function() navigate) async {
    await _commit();
    if (mounted) navigate();
  }

  Future<void> _editSet(int index) async {
    final set = _sets[index];
    final leftCtrl = TextEditingController(text: '${set.leftReps}');
    final rightCtrl = TextEditingController(text: '${set.rightReps}');

    Widget field(String label, TextEditingController c) => TextField(
          controller: c,
          autofocus: label != t('Rechts', 'Right'),
          keyboardType: TextInputType.number,
          style: TextStyle(color: AppColors.text, fontSize: 18),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(color: AppColors.t54),
            suffixText: _isTimed ? 's' : 'Reps',
            suffixStyle: TextStyle(color: AppColors.t38),
          ),
        );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(t('Satz ${index + 1} korrigieren', 'Correct set ${index + 1}'),
            style: TextStyle(color: AppColors.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _isDual
              ? [field(t('Links', 'Left'), leftCtrl), const SizedBox(height: 8), field(t('Rechts', 'Right'), rightCtrl)]
              : [field(_isTimed ? t('Sekunden', 'Seconds') : t('Wiederholungen', 'Reps'), leftCtrl)],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Abbrechen', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Speichern', 'Save'))),
        ],
      ),
    );
    if (ok != true) return;

    final l = (int.tryParse(leftCtrl.text.trim()) ?? set.leftReps)
        .clamp(0, _isTimed ? 3600 : 999);
    final r = _isDual
        ? (int.tryParse(rightCtrl.text.trim()) ?? set.rightReps).clamp(0, 999)
        : 0;
    setState(() {
      _sets[index] =
          SetResult(leftReps: l, rightReps: r, duration: set.duration);
    });
  }

  void _backToExerciseSelect() {
    _leave(() => Navigator.of(context).popUntil((route) => route.isFirst));
  }

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final totalLeft = _sets.fold<int>(0, (sum, s) => sum + s.leftReps);
    final totalRight = _sets.fold<int>(0, (sum, s) => sum + s.rightReps);
    final totalReps = totalLeft + totalRight;
    final isDual = trackingConfigs[widget.config.exercise]?.mode ==
        TrackingMode.dualIndependent;

    final advice = _isTimed ? null : calculateWeightAdvice(
      currentWeight: widget.config.weightKg,
      targetReps: widget.config.targetReps,
      sets: _sets,
      isDual: isDual,
    );

    final scaffold = Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),
                      Icon(Icons.emoji_events,
                          color: AppColors.cyan, size: 52),
                      const SizedBox(height: 10),
                      Text(
                        t('Übung abgeschlossen', 'Exercise completed'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        widget.config.exercise.label,
                        textAlign: TextAlign.center,
                        style:
                            TextStyle(color: AppColors.t54, fontSize: 13),
                      ),
                      ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: AppColors.cyan.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.bolt,
                                  color: AppColors.cyan, size: 18),
                              const SizedBox(width: 6),
                              Text(t('+$_earnedXp XP für diese Übung', '+$_earnedXp XP for this exercise'),
                                  style: TextStyle(
                                      color: AppColors.text,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                      if (_isNewRecord) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.amber.shade700,
                                Colors.amber.shade400
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.amber.withValues(alpha: 0.4),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.military_tech, color: Colors.white),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  t('Neuer Rekord: bester Satz mit diesem Gewicht!', 'New record: best set with this weight!'),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      isDual
                          ? Row(
                              children: [
                                Expanded(
                                    child: _StatBox(
                                        label: t('LINKS', 'LEFT'), value: '$totalLeft')),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: _StatBox(
                                        label: t('RECHTS', 'RIGHT'), value: '$totalRight')),
                              ],
                            )
                          : _isTimed
                              ? _StatBox(
                                  label: t('ZEIT GEHALTEN', 'TIME HELD'),
                                  value: formatSeconds(totalReps))
                              : _StatBox(label: t('REPS GESAMT', 'TOTAL REPS'), value: '$totalReps'),
                      const SizedBox(height: 12),
                      _StatBox(
                        label: t('GESAMTDAUER', 'TOTAL DURATION'),
                        value: _format(widget.totalElapsed),
                      ),
                      if (advice != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: (advice.isIncrease
                                      ? Colors.green
                                      : Colors.orange)
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                advice.isIncrease
                                    ? Icons.trending_up
                                    : Icons.trending_down,
                                color: advice.isIncrease
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  advice.message,
                                  style: TextStyle(
                                    color: AppColors.t70,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Text(
                        _isTimed
                            ? t('Tipp auf einen Satz, um die Zeit zu korrigieren.', 'Tap a set to correct the time.')
                            : t('Falsch gezählt? Tipp auf einen Satz, um die Reps zu korrigieren.', 'Miscounted? Tap a set to correct the reps.'),
                        style: TextStyle(color: AppColors.t38, fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < _sets.length; i++) ...[
                        GestureDetector(
                          onTap: () => _editSet(i),
                          child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.t12),
                          ),
                          child: Row(
                            children: [
                              Text(
                                t('Satz ${i + 1}', 'Set ${i + 1}'),
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                isDual
                                    ? 'L ${_sets[i].leftReps} · R ${_sets[i].rightReps}'
                                    : formatAmount(widget.config.exercise, _sets[i].leftReps),
                                style: TextStyle(color: AppColors.t54),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _format(_sets[i].duration),
                                style: TextStyle(
                                  color: AppColors.cyan,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(Icons.edit_outlined,
                                  color: AppColors.t38, size: 16),
                            ],
                          ),
                        ),
                        ),
                        if (i < _sets.length - 1)
                          const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (widget.session != null) ...[
                Builder(builder: (context) {
                  final isLastInPlan = widget.session!.results.keys.length ==
                      widget.session!.exercises.length;
                  return SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () => _leave(() {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => isLastInPlan
                                ? PlanSummaryScreen.live(session: widget.session!)
                                : PlanProgressScreen(session: widget.session!),
                          ),
                        );
                      }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8E2DE2),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        isLastInPlan ? t('Training beenden', 'End workout') : t('Weiter zum Trainingsplan', 'Continue to workout plan'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  );
                }),
              ] else
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _backToExerciseSelect,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8E2DE2),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'OK',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (widget.session == null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _backToExerciseSelect();
        },
        child: scaffold,
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final allDone = widget.session!.exercises
            .every((e) => widget.session!.results.containsKey(e));
        if (allDone) {
          await _commit();
          if (!context.mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => PlanSummaryScreen.live(session: widget.session!),
            ),
          );
          return;
        }

        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text(t('Training beenden?', 'End workout?'),
                style: TextStyle(color: AppColors.text)),
            content: Text(
              t('Willst du wirklich das Training beenden?', 'Do you really want to end the workout?'),
              style: TextStyle(color: AppColors.t70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t('Abbrechen', 'Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(t('Beenden', 'End'),
                    style: TextStyle(color: Colors.redAccent)),
              ),
            ],
          ),
        );
        if (confirmed == true && context.mounted) {
          await _commit();
          if (!context.mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => PlanSummaryScreen.live(session: widget.session!),
            ),
          );
        }
      },
      child: scaffold,
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.t12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: AppColors.t38,
              fontSize: 11,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}