import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/workout_plan.dart';
import 'plan_progress_screen.dart';
import '../../domain/workout_session.dart';
import '../../domain/workout_history.dart';
import '../../domain/xp_service.dart';
import '../../domain/quest_service.dart'; // mondayOf, thisWeekPlanEntries
import '../../../../core/user_prefs_service.dart';
import '../../../../core/supabase_kv.dart';
import '../../domain/badge_watcher.dart';
import '../../../../core/home_widget_service.dart';
import '../../../../core/notification_service.dart';
import '../../../../core/camera_access.dart';
import '../../../../core/l10n.dart';

class MainDashboardScreen extends StatefulWidget {
  const MainDashboardScreen({super.key});

  @override
  State<MainDashboardScreen> createState() => _MainDashboardScreenState();
}

class _MainDashboardScreenState extends State<MainDashboardScreen> {
  List<WorkoutPlan> _favoritePlans = [];
  int _weekCount = 0;
  int _weeklyGoal = UserPrefsService.defaultWeeklyGoal;
  int _streak = 0;
  int _totalXp = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
    WorkoutHistoryService.version.addListener(_load);
    _checkWelcomeBack();
    BadgeWatcher.check(); // Ausgangsstand merken, damit neue Badges aufpoppen
  }

  /// Nach 14+ Tagen ohne App-Start: kurze Willkommen-zurück-Nachricht.
  Future<void> _checkWelcomeBack() async {
    // Beim allerersten Start zuerst nach der Kamera fragen
    await CameraAccess.askOnFirstStart(context);
    try {
      final raw = await SupabaseKV.getString('last_app_open');
      await SupabaseKV.setString(
          'last_app_open', DateTime.now().toUtc().toIso8601String());
      final last = raw != null ? DateTime.tryParse(raw) : null;
      if (last == null || DateTime.now().toUtc().difference(last).inDays < 14) {
        await _checkWeight();
        return;
      }
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Row(
            children: [
              Icon(Icons.waving_hand, color: Colors.amber),
              SizedBox(width: 10),
              Text(t('Willkommen zurück!', 'Welcome back!'), style: TextStyle(color: AppColors.text)),
            ],
          ),
          content: Text(
            t('Schön, dass du wieder da bist! Starte locker mit einem Training – dein neues Wochenziel wartet schon.', 'Great to have you back! Ease in with a workout – your new weekly goal is waiting.'),
            style: TextStyle(color: AppColors.t70),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(t('Los geht\'s', 'Let\'s go'))),
          ],
        ),
      );
    } catch (_) {}
  }

  /// Alle ~2 Monate: Stimmt dein Gewicht noch?
  Future<void> _checkWeight() async {
    if (!await UserPrefsService.isWeightCheckDue()) return;
    final weight = await SupabaseKV.getDouble('weight_kg');
    if (!mounted) return;
    final ctrl = TextEditingController(text: weight?.toStringAsFixed(0) ?? '');
    var editing = false;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Row(
            children: [
              Icon(Icons.monitor_weight_outlined, color: AppColors.cyan),
              SizedBox(width: 10),
              Text(t('Stimmt dein Gewicht noch?', 'Is your weight still correct?'),
                  style: TextStyle(color: AppColors.text, fontSize: 18)),
            ],
          ),
          content: editing
              ? TextField(
                  controller: ctrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(color: AppColors.text),
                  decoration: InputDecoration(
                    suffixText: 'kg',
                    suffixStyle: TextStyle(color: AppColors.t54),
                  ),
                )
              : Text(
                  weight != null
                      ? t('Aktuell gespeichert: ${weight.toStringAsFixed(0)} kg.\nDas Gewicht wird für die Kalorienberechnung genutzt.', 'Currently saved: ${weight.toStringAsFixed(0)} kg.\nYour weight is used to calculate calories.')
                      : t('Das Gewicht wird für die Kalorienberechnung genutzt.', 'Your weight is used to calculate calories.'),
                  style: TextStyle(color: AppColors.t70),
                ),
          actions: editing
              ? [
                  TextButton(
                    onPressed: () async {
                      final v = double.tryParse(
                          ctrl.text.trim().replaceAll(',', '.'));
                      if (v == null || v < 30 || v > 300) return;
                      await UserPrefsService.setWeight(v);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(t('Speichern', 'Save')),
                  ),
                ]
              : [
                  TextButton(
                    onPressed: () => setD(() => editing = true),
                    child: Text(t('Ändern', 'Change')),
                  ),
                  TextButton(
                    onPressed: () async {
                      await UserPrefsService.markWeightConfirmed();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(t('Passt', 'Looks right')),
                  ),
                ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    WorkoutHistoryService.version.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final plans = await WorkoutPlanService.getAll();
    final history = await WorkoutHistoryService.getAll(); // neueste zuerst
    final planHistory = history.where((e) => e.planId != null).toList();
    final weekEntries = thisWeekPlanEntries(history);

    // Streak: aktuelle Woche zählt nur, wenn schon trainiert wurde
    final monday = mondayOf(DateTime.now());
    var week = weekEntries.isNotEmpty
        ? monday
        : monday.subtract(const Duration(days: 7));
    var streak = 0;
    while (streak <= 104) {
      final weekEnd = week.add(const Duration(days: 7));
      final has = planHistory
          .any((e) => !e.date.isBefore(week) && e.date.isBefore(weekEnd));
      if (!has) break;
      streak++;
      week = week.subtract(const Duration(days: 7));
    }

    final xp = await XpService.getTotalXp();
    final weeklyGoal = await UserPrefsService.getWeeklyGoal();

    final favorites = plans.where((p) => p.isFavorite).toList();
    HomeWidgetService.update(
      streak: streak,
      activeThisWeek: weekEntries.isNotEmpty,
    );
    NotificationService.reschedule(
      weekCount: weekEntries.length,
      weeklyGoal: weeklyGoal,
      streak: streak,
    );

    if (mounted) {
      setState(() {
        _favoritePlans = favorites;
        _weekCount = weekEntries.length;
        _weeklyGoal = weeklyGoal;
        _streak = streak;
        _totalXp = xp;
        _loaded = true;
      });
    }
  }

  void _startPlan(WorkoutPlan plan) {
    if (plan.exercises.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(t('Ein Trainingsplan braucht mindestens 3 Übungen.', 'A workout plan needs at least 3 exercises.'))),
      );
      return;
    }
    final available = plan.exercises.where((e) => e.isAvailable).toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('Dieser Plan enthält noch keine Übungen.', 'This plan doesn\'t contain any exercises yet.'))),
      );
      return;
    }
    final session = WorkoutSession(
      exercises: available,
      planId: plan.id,
      planName: plan.name,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PlanProgressScreen(session: session)),
    );
  }

  static TextStyle get _sectionStyle => TextStyle(
    color: AppColors.t38,
    fontSize: 11,
    letterSpacing: 1.5,
    fontWeight: FontWeight.bold,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 12),
            ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: [AppColors.cyan, Color(0xFF8E2DE2)],
              ).createShader(bounds),
              child: Text(
                'WORKOUT HERO',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppColors.text,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              t('Bereit für dein Training?', 'Ready for your workout?'),
              style: TextStyle(color: AppColors.t54, fontSize: 13),
            ),
            if (_loaded) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  _HeaderPill(
                    icon: Icons.bolt,
                    color: AppColors.cyan,
                    text: 'Level ${XpService.levelInfoFor(_totalXp).level}',
                  ),
                  const SizedBox(width: 10),
                  _HeaderPill(
                    icon: Icons.local_fire_department,
                    color: Colors.orange,
                    text: t('$_streak ${_streak == 1 ? 'Woche' : 'Wochen'} Streak', '$_streak ${_streak == 1 ? 'week' : 'weeks'} streak'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            if (!_loaded)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              Text(t('DIESE WOCHE', 'THIS WEEK'), style: _sectionStyle),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.t12),
                ),
                child: Row(
                  children: [
                    _WeeklyGoalRing(done: _weekCount, goal: _weeklyGoal),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _weekCount >= _weeklyGoal
                                ? t('Wochenziel geschafft!', 'Weekly goal reached!')
                                : t('Noch ${_weeklyGoal - _weekCount} Training${_weeklyGoal - _weekCount == 1 ? '' : 's'}', '${_weeklyGoal - _weekCount} more workout${_weeklyGoal - _weekCount == 1 ? '' : 's'}'),
                            style: TextStyle(
                              color: _weekCount >= _weeklyGoal
                                  ? AppColors.green
                                  : AppColors.text,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t('Ziel: $_weeklyGoal× pro Woche · änderbar in den Einstellungen', 'Goal: $_weeklyGoal× per week · change it in settings'),
                            style: TextStyle(
                                color: AppColors.t38, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Favoriten
              const SizedBox(height: 24),
              Text(t('FAVORITEN', 'FAVORITES'), style: _sectionStyle),
              const SizedBox(height: 10),
              if (_favoritePlans.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.t12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.star_border, color: AppColors.t38, size: 28),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t('Noch keine Favoriten', 'No favorites yet'),
                                style: TextStyle(
                                    color: AppColors.text,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14)),
                            SizedBox(height: 4),
                            Text(
                              t('Geh zum Tab "Pläne" und tipp bei einem Plan auf den Stern. Er erscheint dann hier zum schnellen Starten.', 'Go to the "Plans" tab and tap the star on a plan. It will then appear here for quick starting.'),
                              style: TextStyle(color: AppColors.t54, fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final plan in _favoritePlans) ...[
                  Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _startPlan(plan),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: const Color(0xFF8E2DE2)
                                  .withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 26),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(plan.name,
                                      style: TextStyle(
                                          color: AppColors.text,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16)),
                                  const SizedBox(height: 2),
                                  Text(t('${plan.exercises.length} Übungen', '${plan.exercises.length} exercises'),
                                      style: TextStyle(
                                          color: AppColors.t54, fontSize: 12)),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right,
                                color: AppColors.t38, size: 26),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Ring mit X/Y Trainings diese Woche.
class _WeeklyGoalRing extends StatelessWidget {
  final int done;
  final int goal;
  const _WeeklyGoalRing({required this.done, required this.goal});

  @override
  Widget build(BuildContext context) {
    final ratio = goal == 0 ? 0.0 : (done / goal).clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: 84,
      height: 84,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: ratio),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => CustomPaint(
          painter: _RingPainter(value, complete: done >= goal),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$done/$goal',
                    style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 18)),
                Text(t('Woche', 'Week'),
                    style: TextStyle(color: AppColors.t38, fontSize: 10)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final bool complete;
  _RingPainter(this.value, {required this.complete});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);

    canvas.drawArc(
      arcRect,
      0,
      2 * pi,
      false,
      Paint()
        ..color = AppColors.t10
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    if (value <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        // Verlauf nur über den gefüllten Teil, beginnend oben (12 Uhr)
        transform: const GradientRotation(-pi / 2),
        colors: complete
            ? [Colors.green, AppColors.green]
            : [Color(0xFF8E2DE2), AppColors.cyan],
        stops: [0.0, value.clamp(0.02, 1.0).toDouble()],
      ).createShader(rect);
    // Gerade Enden zeichnen, sonst ragt die runde Kappe am Start in den
    // Bereich mit der Endfarbe. Runde Enden als Punkte in passender Farbe.
    paint.strokeCap = StrokeCap.butt;
    canvas.drawArc(arcRect, -pi / 2, 2 * pi * value, false, paint);

    final center = arcRect.center;
    final r = arcRect.width / 2;
    final startColor = complete ? Colors.green : const Color(0xFF8E2DE2);
    final endColor = complete ? AppColors.green : AppColors.cyan;
    Offset at(double angle) => center + Offset(cos(angle), sin(angle)) * r;
    canvas.drawCircle(at(-pi / 2), stroke / 2, Paint()..color = startColor);
    canvas.drawCircle(
        at(-pi / 2 + 2 * pi * value), stroke / 2, Paint()..color = endColor);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.complete != complete;
}

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _HeaderPill(
      {required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 5),
          Text(text,
              style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w600,
                  fontSize: 13)),
        ],
      ),
    );
  }
}
