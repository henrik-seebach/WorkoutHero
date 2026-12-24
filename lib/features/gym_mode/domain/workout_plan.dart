import 'exercise.dart';
import 'json_helpers.dart';
import '../../../core/supabase_kv.dart';
import '../../../core/l10n.dart';

class WorkoutPlan {
  final String id;
  String name;
  bool isFavorite;
  /// Vorgefertigter Beispielplan (wird beim ersten Start angelegt)
  bool isExample;
  List<Exercise> exercises;

  WorkoutPlan({
    required this.id,
    required this.name,
    this.isFavorite = false,
    this.isExample = false,
    List<Exercise>? exercises,
  }) : exercises = exercises ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isFavorite': isFavorite,
        'isExample': isExample,
        'exercises': exercises.map((e) => e.name).toList(),
      };

  factory WorkoutPlan.fromJson(Map<String, dynamic> json) => WorkoutPlan(
        id: json['id'] as String,
        name: json['name'] as String,
        isFavorite: json['isFavorite'] as bool? ?? false,
        isExample: json['isExample'] as bool? ?? false,
        exercises: (json['exercises'] as List)
            .map((n) => Exercise.values.byName(n as String))
            .toList(),
      );
}

class WorkoutPlanService {
  static const _key = 'workout_plans';

  static const _seededKey = 'example_plans_seeded';
  static bool _seedChecked = false;

  /// Beim ersten Start: zwei Einsteiger-Pläne anlegen, wenn noch keine Pläne da sind.
  static Future<void> _ensureExamples() async {
    if (_seedChecked) return;
    _seedChecked = true;
    if (await SupabaseKV.getBool(_seededKey) == true) return;
    await SupabaseKV.setBool(_seededKey, true);
    final existing = await SupabaseKV.getStringList(_key) ?? [];
    if (existing.isNotEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await saveAll([
      WorkoutPlan(
        id: 'example_$now',
        name: t('Ganzkörper Einsteiger', 'Full Body Beginner'),
        isExample: true,
        exercises: [Exercise.squats, Exercise.pushups, Exercise.bicepCurls, Exercise.plank],
      ),
      WorkoutPlan(
        id: 'example_${now + 1}',
        name: t('Beine & Bauch', 'Legs & Core'),
        isExample: true,
        exercises: [Exercise.squats, Exercise.gluteBridge, Exercise.calfRaise, Exercise.mountainClimbers],
      ),
    ]);
  }

  /// Nach Abmelden/Kontowechsel erneut prüfen.
  static void resetSeedCheck() => _seedChecked = false;

  static Future<List<WorkoutPlan>> getAll() async {
    await _ensureExamples();
    final raw = await SupabaseKV.getStringList(_key) ?? [];
    return raw.map((s) => WorkoutPlan.fromJson(jsonDecodeSafe(s))).toList();
  }

  static Future<void> saveAll(List<WorkoutPlan> plans) async {
    await SupabaseKV.setStringList(
      _key,
      plans.map((p) => jsonEncodeSafe(p.toJson())).toList(),
    );
  }

  static Future<WorkoutPlan> createPlan(String name) async {
    final plans = await getAll();
    final plan = WorkoutPlan(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
    );
    plans.add(plan);
    await saveAll(plans);
    return plan;
  }

  static Future<void> updatePlan(WorkoutPlan updated) async {
    final plans = await getAll();
    final index = plans.indexWhere((p) => p.id == updated.id);
    if (index != -1) {
      plans[index] = updated;
      await saveAll(plans);
    }
  }

  static Future<void> deletePlan(String id) async {
    final plans = await getAll();
    plans.removeWhere((p) => p.id == id);
    await saveAll(plans);
  }

  static Future<void> addExerciseToPlan(String planId, Exercise exercise) async {
    final plans = await getAll();
    final plan = plans.firstWhere((p) => p.id == planId);
    plan.exercises.add(exercise);
    await saveAll(plans);
  }
}