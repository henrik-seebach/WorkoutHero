import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/support_service.dart';
import '../../domain/exercise.dart';
import '../../domain/workout_plan.dart';
import 'set_config_screen.dart';
import 'highscore_screen.dart';
import '../../../../core/l10n.dart';

IconData _equipmentIcon(EquipmentType type) {
  switch (type) {
    case EquipmentType.bodyweight:
      return Icons.accessibility_new;
    case EquipmentType.freeWeight:
      return Icons.fitness_center;
    case EquipmentType.machine:
      return Icons.build;
  }
}

class ExerciseSelectScreen extends StatefulWidget {
  const ExerciseSelectScreen({super.key});

  @override
  State<ExerciseSelectScreen> createState() => _ExerciseSelectScreenState();
}

class _ExerciseSelectScreenState extends State<ExerciseSelectScreen> {
  MuscleGroup? _muscleFilter;
  EquipmentType? _equipmentFilter;
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Deutsche Suchbegriffe, damit z.B. "Kniebeuge" Squats findet.
  static const _aliases = {
    Exercise.bicepCurls: 'bizeps curls hantel',
    Exercise.tricepExtension: 'trizeps strecken',
    Exercise.pushups: 'liegestütze liegestütz',
    Exercise.benchPress: 'bankdrücken',
    Exercise.chestFly: 'butterfly fliegende',
    Exercise.pullUps: 'klimmzüge klimmzug',
    Exercise.latPulldown: 'latzug',
    Exercise.barbellRow: 'rudern langhantelrudern',
    Exercise.deadlift: 'kreuzheben',
    Exercise.squats: 'kniebeugen kniebeuge',
    Exercise.legPress: 'beinpresse',
    Exercise.legExtension: 'beinstrecker',
    Exercise.legCurl: 'beinbeuger',
    Exercise.calfRaise: 'wadenheben',
    Exercise.gluteBridge: 'hüftheben beckenheben',
    Exercise.shoulderPress: 'schulterdrücken',
    Exercise.overheadPress: 'überkopfdrücken military press',
    Exercise.dips: 'barrenstütz',
    Exercise.plank: 'unterarmstütz',
    Exercise.mountainClimbers: 'bergsteiger',
    Exercise.burpees: 'liegestützsprung',
  };

  bool _matches(Exercise e) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final haystack = [
      e.label,
      _aliases[e] ?? '',
      ...e.muscleGroups.map((m) => m.label),
    ].join(' ').toLowerCase();
    // Alle eingegebenen Wörter müssen vorkommen
    return q.split(RegExp(r'\s+')).every(haystack.contains);
  }

  int get _activeFilterCount =>
      (_muscleFilter != null ? 1 : 0) + (_equipmentFilter != null ? 1 : 0);

  Future<void> _openFilterSheet() async {
    MuscleGroup? tempMuscle = _muscleFilter;
    EquipmentType? tempEquipment = _equipmentFilter;
    final bottomSafe = MediaQuery.of(context).viewPadding.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.85;

    await showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Filter',
                            style: TextStyle(
                                color: AppColors.text,
                                fontSize: 18,
                                fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              setSheetState(() {
                                tempMuscle = null;
                                tempEquipment = null;
                              });
                            },
                            child: Text(t('Zurücksetzen', 'Reset')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(t('MUSKELGRUPPE', 'MUSCLE GROUP'),
                          style: TextStyle(
                              color: AppColors.t38,
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: MuscleGroup.values.map((g) {
                          final active = tempMuscle == g;
                          return _SheetChip(
                            label: g.label,
                            active: active,
                            onTap: () => setSheetState(
                                () => tempMuscle = active ? null : g),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      Text(t('ÜBUNGSART', 'EXERCISE TYPE'),
                          style: TextStyle(
                              color: AppColors.t38,
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: EquipmentType.values.map((e) {
                          final active = tempEquipment == e;
                          final label = switch (e) {
                            EquipmentType.bodyweight => t('Körpergewicht', 'Bodyweight'),
                            EquipmentType.freeWeight => t('Freihantel', 'Free weight'),
                            EquipmentType.machine => t('Gerät', 'Machine'),
                          };
                          return _SheetChip(
                            label: label,
                            active: active,
                            onTap: () => setSheetState(
                                () => tempEquipment = active ? null : e),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              // Butto
                SafeArea(
  top: false,
  child: Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, bottomSafe + 30), // war +20
    child: SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: () {
          setState(() {
            _muscleFilter = tempMuscle;
            _equipmentFilter = tempEquipment;
          });
          Navigator.pop(ctx);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF8E2DE2),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(t('Anwenden', 'Apply'),
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    ),
  ),
),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = Exercise.values
        .where((e) =>
            (_muscleFilter == null || e.muscleGroups.contains(_muscleFilter)) &&
            (_equipmentFilter == null || e.equipmentType == _equipmentFilter) &&
            _matches(e))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Übungen', 'Exercises')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                style: TextStyle(color: AppColors.text),
                decoration: InputDecoration(
                  hintText: t('Übung suchen …', 'Search exercise …'),
                  hintStyle: TextStyle(color: AppColors.t38),
                  prefixIcon: Icon(Icons.search, color: AppColors.t54),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(Icons.close, color: AppColors.t38, size: 18),
                          onPressed: () => setState(() {
                            _searchCtrl.clear();
                            _query = '';
                          }),
                        ),
                  filled: true,
                  fillColor: AppColors.surface,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.t12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.t12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF8E2DE2)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _openFilterSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.t12),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.tune,
                                  color: AppColors.t70, size: 18),
                              const SizedBox(width: 10),
                              Text(
                                _activeFilterCount == 0
                                    ? t('Alle Übungen', 'All exercises')
                                    : t('$_activeFilterCount Filter aktiv', '$_activeFilterCount filters active'),
                                style: TextStyle(
                                    color: AppColors.t70, fontSize: 13),
                              ),
                              const Spacer(),
                              if (_activeFilterCount > 0)
                                GestureDetector(
                                  onTap: () => setState(() {
                                    _muscleFilter = null;
                                    _equipmentFilter = null;
                                  }),
                                  child: Icon(Icons.close,
                                      color: AppColors.t38, size: 18),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                itemCount: filtered.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index == filtered.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (filtered.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16, top: 20),
                              child: Text(
                                t('Keine Übung gefunden.', 'No exercise found.'),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.t54),
                              ),
                            ),
                          OutlinedButton.icon(
                        onPressed: () => SupportService.showMessageDialog(
                          context,
                          type: 'exercise_request',
                          title: t('Übung anfragen', 'Request exercise'),
                          intro:
                              t('Dir fehlt eine Übung? Schreib kurz, welche – wir nehmen sie in die App auf.', 'Missing an exercise? Tell us which one – we\'ll add it to the app.'),
                          hint: t('z.B. Hip Thrust mit Langhantel', 'e.g. barbell hip thrust'),
                        ),
                        icon: Icon(Icons.add_circle_outline,
                            color: AppColors.t70),
                        label: Text(t('Übung fehlt? Jetzt anfragen', 'Missing an exercise? Request it'),
                            style: TextStyle(color: AppColors.t70)),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: AppColors.t24),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                        ],
                      ),
                    );
                  }
                  final exercise = filtered[index];
                  return _ExerciseCard(exercise: exercise);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SheetChip(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFF8E2DE2) : AppColors.bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: active ? Colors.transparent : AppColors.t12),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : AppColors.t70,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final Exercise exercise;

  const _ExerciseCard({required this.exercise});

  @override
  Widget build(BuildContext context) {
    final enabled = exercise.isAvailable;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled
            ? () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SetConfigScreen(exercise: exercise),
                  ),
                );
              }
            : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 82),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.t12),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF8E2DE2).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  _equipmentIcon(exercise.equipmentType),
                  color: const Color(0xFF8E2DE2),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.label,
                      style: TextStyle(
                        color: enabled ? AppColors.text : AppColors.t38,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: exercise.muscleGroups
                          .map((g) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.t10,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  g.label,
                                  style: TextStyle(
                                      color: AppColors.t54, fontSize: 9.5),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.t12),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.emoji_events,
                          color: Colors.amber, size: 18),
                      onPressed: enabled
                          ? () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      HighscoreScreen(exercise: exercise),
                                ),
                              );
                            }
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.t12),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.add,
                          color: AppColors.t70, size: 18),
                      onPressed: () => _addToPlan(context, exercise),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, color: AppColors.t24, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _addToPlan(BuildContext context, Exercise exercise) async {
  final plans = await WorkoutPlanService.getAll();
  if (!context.mounted) return;

  if (plans.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t('Erstell zuerst einen Trainingsplan.', 'Create a workout plan first.'))),
    );
    return;
  }

  final selected = await showDialog<WorkoutPlan>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      title: Text(t('${exercise.label} hinzufügen zu…', 'Add ${exercise.label} to…'),
          style: TextStyle(color: AppColors.text, fontSize: 16)),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < plans.length; i++) ...[
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(plans[i].name,
                    style: TextStyle(color: AppColors.text)),
                subtitle: Text(t('${plans[i].exercises.length} Übungen', '${plans[i].exercises.length} exercises'),
                    style:
                        TextStyle(color: AppColors.t38, fontSize: 12)),
                onTap: () => Navigator.pop(ctx, plans[i]),
              ),
              if (i < plans.length - 1)
                Divider(color: AppColors.t12, height: 1),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(t('Abbrechen', 'Cancel')),
        ),
      ],
    ),
  );

  if (selected == null || !context.mounted) return;

  final alreadyInPlan = selected.exercises.contains(exercise);
  if (alreadyInPlan) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(t('Nochmal hinzufügen?', 'Add again?'),
            style: TextStyle(color: AppColors.text)),
        content: Text(
          t('"${exercise.label}" ist bereits in "${selected.name}". Trotzdem nochmal hinzufügen?', '"${exercise.label}" is already in "${selected.name}". Add it again anyway?'),
          style: TextStyle(color: AppColors.t70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('Abbrechen', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('Hinzufügen', 'Add')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
  }

  if (!context.mounted) return;
  await WorkoutPlanService.addExerciseToPlan(selected.id, exercise);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t('Zu "${selected.name}" hinzugefügt', 'Added to "${selected.name}"'))),
    );
  }
}