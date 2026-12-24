import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/workout_plan.dart';
import '../../domain/exercise.dart';
import '../../../../core/l10n.dart';

class WorkoutPlanEditScreen extends StatefulWidget {
  final String planId;

  const WorkoutPlanEditScreen({super.key, required this.planId});

  @override
  State<WorkoutPlanEditScreen> createState() => _WorkoutPlanEditScreenState();
}

class _WorkoutPlanEditScreenState extends State<WorkoutPlanEditScreen> {
  WorkoutPlan? _plan;
  TextEditingController? _nameController;
  List<String> _knownTags = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final plans = await WorkoutPlanService.getAll();
    final plan = plans.firstWhere((p) => p.id == widget.planId);
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _nameController = TextEditingController(text: plan.name);
      _knownTags = WorkoutPlanService.allTags(plans);
    });
  }

  Future<void> _save() async {
    if (_plan == null) return;
    _plan!.name = _nameController!.text.trim();
    _plan!.isExample = false; // bearbeitet = eigener Plan
    await WorkoutPlanService.updatePlan(_plan!);
  }

  Future<void> _addTag() async {
    final existing = _plan!.tags.map((e) => e.toLowerCase()).toSet();
    final suggestions =
        _knownTags.where((t) => !existing.contains(t.toLowerCase())).toList();
    String current = '';
    final tag = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(t('Tag hinzufügen', 'Add tag'),
            style: TextStyle(color: AppColors.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Autocomplete<String>(
              optionsBuilder: (v) {
                final q = v.text.trim().toLowerCase();
                return suggestions.where((s) => s.toLowerCase().contains(q));
              },
              onSelected: (v) => Navigator.pop(ctx, v),
              fieldViewBuilder: (context, controller, focus, onSubmit) => TextField(
                controller: controller,
                focusNode: focus,
                autofocus: true,
                maxLength: 20,
                style: TextStyle(color: AppColors.text),
                decoration: InputDecoration(
                    hintText: t('z. B. Push, Zuhause', 'e.g. Push, Home')),
                onChanged: (v) => current = v,
                onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
              ),
            ),
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(t('Schon verwendet:', 'Already used:'),
                  style: TextStyle(color: AppColors.t38, fontSize: 12)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in suggestions)
                    ActionChip(
                      label: Text(s,
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.tag)),
                      backgroundColor: AppColors.tagBg,
                      side: BorderSide(color: AppColors.tag.withValues(alpha: 0.4)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.pop(ctx, s),
                    ),
                ],
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Abbrechen', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, current.trim()),
            child: Text(t('Hinzufügen', 'Add')),
          ),
        ],
      ),
    );
    if (tag == null || tag.isEmpty) return;
    if (existing.contains(tag.toLowerCase())) return;
    // Schreibweise eines schon bekannten Tags übernehmen
    final known = _knownTags.firstWhere((k) => k.toLowerCase() == tag.toLowerCase(),
        orElse: () => tag);
    setState(() {
      _plan!.tags.add(known);
      if (!_knownTags.contains(known)) _knownTags.add(known);
    });
    await _save();
  }

  // onReorderItem liefert newIndex schon passend (ohne -1-Korrektur)
  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final item = _plan!.exercises.removeAt(oldIndex);
      _plan!.exercises.insert(newIndex, item);
    });
    _save();
  }

  Future<void> _confirmRemoveExercise(int index) async {
    final exercise = _plan!.exercises[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(t('Übung entfernen?', 'Remove exercise?'),
            style: TextStyle(color: AppColors.text)),
        content: Text(
          t('"${exercise.label}" aus diesem Plan entfernen?', 'Remove "${exercise.label}" from this plan?'),
          style: TextStyle(color: AppColors.t70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('Abbrechen', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('Entfernen', 'Remove'),
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() => _plan!.exercises.removeAt(index));
      _save();
    }
  }

  Future<void> _deletePlan() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(t('Plan löschen?', 'Delete plan?'),
            style: TextStyle(color: AppColors.text)),
        content: Text(t('Das kann nicht rückgängig gemacht werden.', 'This cannot be undone.'),
            style: TextStyle(color: AppColors.t70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('Abbrechen', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('Löschen', 'Delete'),
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await WorkoutPlanService.deletePlan(widget.planId);
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _openAddExercisesDialog() async {
    final selected = <Exercise>{};

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          title: Text(t('Übungen hinzufügen', 'Add exercises'),
              style: TextStyle(color: AppColors.text, fontSize: 16)),
          contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: Exercise.values.length,
              itemBuilder: (context, index) {
                final exercise = Exercise.values[index];
                final isChecked = selected.contains(exercise);
                return CheckboxListTile(
                  value: isChecked,
                  dense: true,
                  activeColor: const Color(0xFF8E2DE2),
                  onChanged: (checked) {
                    setDialogState(() {
                      if (checked == true) {
                        selected.add(exercise);
                      } else {
                        selected.remove(exercise);
                      }
                    });
                  },
                  title: Text(exercise.label,
                      style: TextStyle(color: AppColors.text)),
                  subtitle: Wrap(
                    spacing: 4,
                    runSpacing: 2,
                    children: exercise.muscleGroups
                        .map((g) => Text(
                              g.label,
                              style: TextStyle(
                                  color: AppColors.t38, fontSize: 10),
                            ))
                        .toList(),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Abbrechen', 'Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Hinzufügen (${selected.length})', 'Add (${selected.length})')),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && selected.isNotEmpty) {
      setState(() => _plan!.exercises.addAll(selected));
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_plan == null || _nameController == null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Plan bearbeiten', 'Edit plan')),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _openAddExercisesDialog,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: _deletePlan,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: TextField(
                controller: _nameController,
                onChanged: (_) => _save(),
                style: TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
                decoration: InputDecoration(labelText: t('Plan-Name', 'Plan name')),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final tag in _plan!.tags)
                      InputChip(
                        label: Text(tag,
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.tag)),
                        backgroundColor: AppColors.tagBg,
                        side: BorderSide(color: AppColors.tag.withValues(alpha: 0.4)),
                        deleteIconColor: AppColors.tag,
                        visualDensity: VisualDensity.compact,
                        onDeleted: () {
                          setState(() => _plan!.tags.remove(tag));
                          _save();
                        },
                      ),
                    if (_plan!.tags.length < 6)
                      ActionChip(
                        avatar: Icon(Icons.add, size: 16, color: AppColors.tag),
                        label: Text(t('Tag', 'Tag'),
                            style: TextStyle(fontSize: 12, color: AppColors.tag)),
                        side: BorderSide(color: AppColors.tag.withValues(alpha: 0.4)),
                        visualDensity: VisualDensity.compact,
                        onPressed: _addTag,
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _plan!.exercises.isEmpty
                  ? Center(
                      child: Text(
                        t('Noch keine Übungen.\nMit dem + oben rechts hinzufügen.', 'No exercises yet.\nAdd some with the + at the top right.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.t54),
                      ),
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _plan!.exercises.length,
                      onReorderItem: _reorder,
                      itemBuilder: (context, index) {
                        final exercise = _plan!.exercises[index];
                        return Container(
                          key: ValueKey('${exercise.name}_$index'),
                          margin: const EdgeInsets.only(bottom: 10),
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
                                '${index + 1}',
                                style: TextStyle(
                                    color: AppColors.t38,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      exercise.label,
                                      style: TextStyle(
                                          color: AppColors.text,
                                          fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 5,
                                      runSpacing: 4,
                                      children: exercise.muscleGroups
                                          .map((g) => Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: AppColors.t10,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          999),
                                                ),
                                                child: Text(
                                                  g.label,
                                                  style: TextStyle(
                                                      color: AppColors.t54,
                                                      fontSize: 9.5),
                                                ),
                                              ))
                                          .toList(),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.close,
                                    color: AppColors.t38, size: 20),
                                onPressed: () => _confirmRemoveExercise(index),
                              ),
                              Icon(Icons.drag_handle,
                                  color: AppColors.t24),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}