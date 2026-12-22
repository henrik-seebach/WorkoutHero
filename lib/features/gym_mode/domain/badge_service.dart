import 'exercise.dart';
import 'workout_history.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/l10n.dart';

class BadgeTier {
  final String label;
  final int threshold;
  const BadgeTier(this.label, this.threshold);
}

class BadgeProgress {
  final String currentTier; // null wenn noch keine Stufe erreicht
  final int currentValue;
  final BadgeTier? nextTier;
  BadgeProgress({required this.currentTier, required this.currentValue, this.nextTier});
}

class BadgeDef {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final List<BadgeTier> tiers;
  final int Function(List<WorkoutHistoryEntry> history) valueFn;

  const BadgeDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.tiers,
    required this.valueFn,
  });
  // evaluate() bleibt unverändert
  BadgeProgress evaluate(List<WorkoutHistoryEntry> history) {
    final value = valueFn(history);
    String? current;
    BadgeTier? next;
    for (final tier in tiers) {
      if (value >= tier.threshold) {
        current = tier.label;
      } else {
        next = tier;
        break;
      }
    }
    return BadgeProgress(currentTier: current ?? '', currentValue: value, nextTier: next);
  }
}

int _repsFor(List<WorkoutHistoryEntry> history, Exercise exercise) {
  var total = 0;
  for (final entry in history) {
    final sets = entry.results[exercise];
    if (sets == null) continue;
    total += sets.fold<int>(0, (s, r) => s + r.leftReps + r.rightReps);
  }
  return total;
}

int _totalRepsAll(List<WorkoutHistoryEntry> history) =>
    history.fold<int>(0, (sum, e) => sum + e.totalReps);

int _weekendWorkouts(List<WorkoutHistoryEntry> history) => history
    .where((e) =>
        e.date.weekday == DateTime.saturday || e.date.weekday == DateTime.sunday)
    .length;

/// Übungen, bei denen jeder Satz das Ziel erreicht hat.
int _targetsHit(List<WorkoutHistoryEntry> history) {
  var count = 0;
  for (final entry in history) {
    for (final ex in entry.results.entries) {
      final target = entry.targetReps[ex.key];
      if (target == null || ex.value.isEmpty) continue;
      if (ex.value.every((s) => s.leftReps + s.rightReps >= target)) count++;
    }
  }
  return count;
}

/// Meiste verschiedene Übungen in einem einzigen Training.
int _maxExercisesInOneSession(List<WorkoutHistoryEntry> history) {
  if (history.isEmpty) return 0;
  return history
      .map((e) => e.results.length)
      .reduce((a, b) => a > b ? a : b);
}

int _totalCalories(List<WorkoutHistoryEntry> history) =>
    history.fold<int>(0, (sum, e) => sum + (e.caloriesBurned ?? 0));

const _repTiers = [
  BadgeTier('Bronze', 100),
  BadgeTier('Silber', 1000),
  BadgeTier('Gold', 10000),
];

BadgeDef _repBadge(Exercise ex, String title, IconData icon) => BadgeDef(
      id: '${ex.name}_reps',
      title: title,
      description: t('Sammle insgesamt so viele ${ex.label}-Wiederholungen wie möglich.', 'Collect as many ${ex.label} reps as possible in total.'),
      icon: icon,
      tiers: _repTiers,
      valueFn: (h) => _repsFor(h, ex),
    );

DateTime _mondayOf(DateTime d) => DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

int _maxWeekStreak(List<WorkoutHistoryEntry> history) {
  if (history.isEmpty) return 0;
  final weeks = history.map((e) => _mondayOf(e.date)).toSet().toList()..sort();
  var best = 1;
  var current = 1;
  for (var i = 1; i < weeks.length; i++) {
    final diff = weeks[i].difference(weeks[i - 1]).inDays;
    if (diff == 7) {
      current++;
    } else {
      current = 1;
    }
    if (current > best) best = current;
  }
  return best;
}

bool _hasNightOwlWorkout(List<WorkoutHistoryEntry> history) {
  return history.any((e) {
    final hour = e.date.hour;
    return hour >= 23 || hour < 2;
  });
}

bool _hasEarlyBirdWorkout(List<WorkoutHistoryEntry> history) {
  return history.any((e) => e.date.hour < 8);
}

int _allroundedExerciseCount(List<WorkoutHistoryEntry> history) {
  final done = <Exercise>{};
  for (final entry in history) {
    done.addAll(entry.results.keys);
  }
  return done.length;
}

int _longestSessionMinutes(List<WorkoutHistoryEntry> history) {
  if (history.isEmpty) return 0;
  return history
      .map((e) => e.totalDuration.inMinutes)
      .reduce((a, b) => a > b ? a : b);
}

List<BadgeDef> get badgeDefs => [
  // --- Reps gesamt über alle Übungen ---
  BadgeDef(
    id: 'total_reps_all',
    title: 'Rep-Champion',
    description: t('Sammle insgesamt so viele Wiederholungen wie möglich, über alle Übungen hinweg.', 'Collect as many reps as possible in total, across all exercises.'),
    icon: Icons.fitness_center,
    tiers: const [
      BadgeTier('Bronze', 500),
      BadgeTier('Silber', 5000),
      BadgeTier('Gold', 25000),
      BadgeTier('Platin', 100000),
    ],
    valueFn: _totalRepsAll,
  ),

  // --- Eigene Badges pro Körpergewichtsübung (+ Squats) ---
  _repBadge(Exercise.pushups, t('Liegestütz-Legende', 'Push-up Legend'), Icons.sports_martial_arts),
  _repBadge(Exercise.squats, t('Squat-Meister', 'Squat Master'), Icons.airline_seat_legroom_extra),
  _repBadge(Exercise.pullUps, t('Klimmzug-Ass', 'Pull-up Ace'), Icons.sports_gymnastics),
  _repBadge(Exercise.dips, t('Dip-König', 'Dip King'), Icons.vertical_align_bottom),
  _repBadge(Exercise.gluteBridge, t('Brücken-Bauer', 'Bridge Builder'), Icons.architecture),
  _repBadge(Exercise.mountainClimbers, t('Gipfelstürmer', 'Summit Climber'), Icons.terrain),
  _repBadge(Exercise.burpees, t('Burpee-Bestie', 'Burpee Beast'), Icons.bolt),

  // --- Beständigkeit ---
  BadgeDef(
    id: 'streak',
    title: t('Durchhaltevermögen', 'Perseverance'),
    description: t('Trainiere in aufeinanderfolgenden Wochen, ohne eine Woche auszulassen. Die Zahl zählt deine längste zusammenhängende Wochen-Serie.', 'Train in consecutive weeks without skipping a week. The number counts your longest unbroken weekly streak.'),
    icon: Icons.local_fire_department,
    tiers: const [
      BadgeTier('Bronze', 5),
      BadgeTier('Silber', 13),
      BadgeTier('Gold', 26),
      BadgeTier('Platin', 52),
    ],
    valueFn: (h) => _maxWeekStreak(h),
  ),
  BadgeDef(
    id: 'workouts_done',
    title: t('Trainings-Routine', 'Training Routine'),
    description: t('Schließe insgesamt so viele Trainingspläne ab wie möglich.', 'Complete as many workout plans as possible in total.'),
    icon: Icons.event_available,
    tiers: const [BadgeTier('Bronze', 10), BadgeTier('Silber', 25), BadgeTier('Gold', 50), BadgeTier('Platin', 100)],
    valueFn: (h) => h.length,
  ),
  BadgeDef(
    id: 'weekend_warrior',
    title: t('Wochenend-Krieger', 'Weekend Warrior'),
    description: t('Trainiere am Samstag oder Sonntag. Zählt alle Wochenend-Trainings.', 'Train on Saturday or Sunday. Counts all weekend workouts.'),
    icon: Icons.weekend,
    tiers: const [BadgeTier('Bronze', 5), BadgeTier('Silber', 20), BadgeTier('Gold', 50)],
    valueFn: _weekendWorkouts,
  ),

  // --- Leistung ---
  BadgeDef(
    id: 'target_hit',
    title: t('Zielstrebig', 'Determined'),
    description: t('Schaffe bei einer Übung in jedem Satz deine Ziel-Wiederholungen. Zählt jede so abgeschlossene Übung.', 'Hit your target reps in every set of an exercise. Counts every exercise completed this way.'),
    icon: Icons.track_changes,
    tiers: const [BadgeTier('Bronze', 10), BadgeTier('Silber', 50), BadgeTier('Gold', 200)],
    valueFn: _targetsHit,
  ),
  BadgeDef(
    id: 'versatile',
    title: t('Vielseitig', 'Versatile'),
    description: t('Mache möglichst viele verschiedene Übungen in einem einzigen Training.', 'Do as many different exercises as possible in a single workout.'),
    icon: Icons.dashboard_customize,
    tiers: const [BadgeTier('Bronze', 3), BadgeTier('Silber', 5), BadgeTier('Gold', 8)],
    valueFn: _maxExercisesInOneSession,
  ),
  BadgeDef(
    id: 'calories',
    title: t('Kalorienkiller', 'Calorie Crusher'),
    description: t('Verbrenne insgesamt so viele Kalorien wie möglich (geschätzt, nur Trainings mit gespeicherten Kalorien).', 'Burn as many calories as possible in total (estimated, only workouts with saved calories).'),
    icon: Icons.whatshot,
    tiers: const [BadgeTier('Bronze', 1000), BadgeTier('Silber', 10000), BadgeTier('Gold', 50000)],
    valueFn: _totalCalories,
  ),
  BadgeDef(
    id: 'endurance',
    title: t('Ausdauer', 'Endurance'),
    description: t('Absolviere ein einzelnes Training möglichst lange am Stück (in Minuten).', 'Complete a single workout for as long as possible in one go (in minutes).'),
    icon: Icons.timer_outlined,
    tiers: const [BadgeTier('Bronze', 30), BadgeTier('Silber', 45), BadgeTier('Gold', 60)],
    valueFn: (h) => _longestSessionMinutes(h),
  ),

  // --- Besonderes ---
  BadgeDef(
    id: 'night_owl',
    title: t('Nachteule', 'Night Owl'),
    description: t('Schließe ein Training zwischen 23:00 und 2:00 Uhr nachts ab.', 'Finish a workout between 11 pm and 2 am.'),
    icon: Icons.nightlight_round,
    tiers: const [BadgeTier('Freigeschaltet', 1)],
    valueFn: (h) => _hasNightOwlWorkout(h) ? 1 : 0,
  ),
  BadgeDef(
    id: 'early_bird',
    title: t('Frühaufsteher', 'Early Bird'),
    description: t('Schließe ein Training vor 8:00 Uhr morgens ab.', 'Finish a workout before 8 am.'),
    icon: Icons.wb_sunny_outlined,
    tiers: const [BadgeTier('Freigeschaltet', 1)],
    valueFn: (h) => _hasEarlyBirdWorkout(h) ? 1 : 0,
  ),
  BadgeDef(
    id: 'allrounder',
    title: t('Allrounder', 'All-Rounder'),
    description: t('Trainiere jede verfügbare Übung mindestens einmal.', 'Train every available exercise at least once.'),
    icon: Icons.grid_view,
    tiers: [BadgeTier('Gold', Exercise.values.length)],
    valueFn: (h) => _allroundedExerciseCount(h),
  ),
];

Color badgeTierColor(String tier) => switch (tier) {
      'Bronze' => const Color(0xFFCD7F32),
      'Silber' => const Color(0xFFC0C0C0),
      'Gold' => const Color(0xFFFFD700),
      'Platin' => AppColors.cyan,
      'Freigeschaltet' => Colors.amber,
      _ => AppColors.t24,
    };

/// Stufen-Namen sind intern deutsch (Schlüssel) – hier für die Anzeige übersetzen.
String tierLabel(String? tier) => switch (tier) {
      'Silber' => t('Silber', 'Silver'),
      'Platin' => t('Platin', 'Platinum'),
      'Freigeschaltet' => t('Freigeschaltet', 'Unlocked'),
      null => '–',
      _ => tier,
    };
