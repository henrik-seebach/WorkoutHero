import 'package:supabase_flutter/supabase_flutter.dart';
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
  List<String> tags;

  WorkoutPlan({
    required this.id,
    required this.name,
    this.isFavorite = false,
    this.isExample = false,
    List<Exercise>? exercises,
    List<String>? tags,
  })  : exercises = exercises ?? [],
        tags = tags ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isFavorite': isFavorite,
        'isExample': isExample,
        'exercises': exercises.map((e) => e.name).toList(),
        'tags': tags,
      };

  factory WorkoutPlan.fromJson(Map<String, dynamic> json) => WorkoutPlan(
        id: json['id'] as String,
        name: json['name'] as String,
        isFavorite: json['isFavorite'] as bool? ?? false,
        isExample: json['isExample'] as bool? ?? false,
        // Unbekannte Übungen (z. B. aus neuerer App-Version eines Freundes) überspringen
        exercises: (json['exercises'] as List)
            .map((n) => Exercise.values.asNameMap()[n as String])
            .whereType<Exercise>()
            .toList(),
        tags: ((json['tags'] as List?) ?? []).map((e) => e as String).toList(),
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
        tags: [t('Ganzkörper', 'Full body'), t('Anfänger', 'Beginner')],
      ),
      WorkoutPlan(
        id: 'example_${now + 1}',
        name: t('Beine & Bauch', 'Legs & Core'),
        isExample: true,
        exercises: [Exercise.squats, Exercise.gluteBridge, Exercise.calfRaise, Exercise.mountainClimbers],
        tags: [t('Beine', 'Legs'), t('Bauch', 'Core'), t('Anfänger', 'Beginner')],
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

  /// Alle bisher verwendeten Tags (für Vorschläge und Filter), alphabetisch.
  static List<String> allTags(List<WorkoutPlan> plans) {
    final map = <String, String>{};
    for (final p in plans) {
      for (final tag in p.tags) {
        map.putIfAbsent(tag.toLowerCase(), () => tag);
      }
    }
    final list = map.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  /// Plan eines Freundes als eigenen Plan übernehmen (ohne Herkunftsmarkierung).
  static Future<WorkoutPlan> copyPlan(WorkoutPlan source) async {
    final plans = await getAll();
    final plan = WorkoutPlan(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: source.name,
      exercises: List.of(source.exercises),
      tags: List.of(source.tags),
    );
    plans.add(plan);
    await saveAll(plans);
    return plan;
  }

  /// Pläne eines Freundes (leer, wenn nicht befreundet oder ausgeblendet).
  static Future<List<WorkoutPlan>> friendPlans(String userId) async {
    final res = await Supabase.instance.client
        .rpc('friend_workout_plans', params: {'target': userId});
    if (res is! List) return [];
    final out = <WorkoutPlan>[];
    for (final s in res) {
      try {
        final p = WorkoutPlan.fromJson(jsonDecodeSafe(s as String));
        if (p.exercises.isNotEmpty && !p.isExample) out.add(p);
      } catch (_) {}
    }
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  }

  static const visibleKey = 'plans_visible_to_friends';
  static Future<bool> getVisibleToFriends() async =>
      await SupabaseKV.getBool(visibleKey) ?? true;
  static Future<void> setVisibleToFriends(bool v) => SupabaseKV.setBool(visibleKey, v);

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