import 'package:flutter/material.dart';
import '../../../../core/widgets/coach_tour.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/workout_plan.dart';
import 'workout_plan_edit_screen.dart';
import '../../domain/workout_session.dart';
import 'plan_progress_screen.dart';
import '../widgets/plan_tags.dart';
import '../../../../core/l10n.dart';

class WorkoutPlansScreen extends StatefulWidget {
  const WorkoutPlansScreen({super.key});

  @override
  State<WorkoutPlansScreen> createState() => _WorkoutPlansScreenState();
}

class _WorkoutPlansScreenState extends State<WorkoutPlansScreen> {
  List<WorkoutPlan> _plans = [];
  bool _loaded = false;
  final _search = TextEditingController();
  final Set<String> _filterTags = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<WorkoutPlan> get _filtered {
    final q = _search.text.trim().toLowerCase();
    final f = _filterTags.map((e) => e.toLowerCase()).toSet();
    return _plans.where((p) {
      final tags = p.tags.map((e) => e.toLowerCase()).toSet();
      if (!tags.containsAll(f)) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) || tags.any((t) => t.contains(q));
    }).toList();
  }

  Widget _searchHeader(List<String> allTags) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            style: TextStyle(color: AppColors.text),
            decoration: InputDecoration(
              isDense: true,
              hintText: t('Pläne oder Tags suchen', 'Search plans or tags'),
              prefixIcon: Icon(Icons.search, color: AppColors.t38, size: 20),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: Icon(Icons.close, color: AppColors.t38, size: 18),
                      onPressed: () => setState(() => _search.clear()),
                    ),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (allTags.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final tag in allTags) ...[
                    FilterChip(
                      label: Text(tag,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _filterTags.contains(tag) ? Colors.white : AppColors.tag)),
                      selected: _filterTags.contains(tag),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      backgroundColor: AppColors.tagBg,
                      side: BorderSide(color: AppColors.tag.withValues(alpha: 0.4)),
                      selectedColor: AppColors.tag,
                      onSelected: (v) => setState(() {
                        v ? _filterTags.add(tag) : _filterTags.remove(tag);
                      }),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final plans = await WorkoutPlanService.getAll();
    plans.sort((a, b) {
      if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    if (mounted) {
      setState(() {
        _plans = plans;
        _loaded = true;
      });
    }
  }

  Future<void> _createPlan() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(t('Neuer Trainingsplan', 'New workout plan'),
            style: TextStyle(color: AppColors.text)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: AppColors.text),
          decoration: InputDecoration(hintText: t('Name des Plans', 'Plan name')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Abbrechen', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(t('Erstellen', 'Create')),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      final plan = await WorkoutPlanService.createPlan(name);
      await _load();
      if (mounted) {
        Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (_) => WorkoutPlanEditScreen(planId: plan.id),
              ),
            )
            .then((_) => _load());
      }
    }
  }

  Future<void> _toggleFavorite(WorkoutPlan plan) async {
    plan.isFavorite = !plan.isFavorite;
    await WorkoutPlanService.updatePlan(plan);
    _load();
  }

  void _startPlan(WorkoutPlan plan) {
  if (plan.exercises.length < 3) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t('Ein Trainingsplan braucht mindestens 3 Übungen. Tipp auf den Stift, um Übungen hinzuzufügen.', 'A workout plan needs at least 3 exercises. Tap the pencil to add exercises.')),
      ),
    );
    return;
  }
  final available = plan.exercises.where((e) => e.isAvailable).toList();
  if (available.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            t('Noch keine spielbare Übung in diesem Plan. Bicep Curls, Push-ups oder Squats hinzufügen, um zu starten.', 'No playable exercise in this plan yet. Add Bicep Curls, Push-ups or Squats to start.')),
      ),
    );
    return;
  }
  final session = WorkoutSession(
    exercises: available,
    planId: plan.id,
    planName: plan.name,
  );
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => PlanProgressScreen(session: session), // war SetConfigScreen
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Trainingspläne', 'Workout plans')),
        actions: [
          IconButton(
            key: TourKeys.createPlan,
            icon: const Icon(Icons.add),
            onPressed: _createPlan,
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : _plans.isEmpty
              ? Center(
                  child: Text(
                    t('Noch keine Trainingspläne.\nErstell einen mit dem + oben.', 'No workout plans yet.\nCreate one with the + at the top.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.t54),
                  ),
                )
              : SafeArea(
                  child: Builder(builder: (context) {
                    final allTags = WorkoutPlanService.allTags(_plans);
                    // Filter-Tags entfernen, die es nicht mehr gibt
                    _filterTags.removeWhere((f) => !allTags.contains(f));
                    final list = _filtered;
                    return Column(
                    children: [
                      _searchHeader(allTags),
                      Expanded(
                        child: list.isEmpty
                            ? Center(
                                child: Text(t('Keine passenden Pläne.', 'No matching plans.'),
                                    style: TextStyle(color: AppColors.t54)),
                              )
                            : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final plan = list[index];
                      return Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _startPlan(plan),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 82),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.t12),
                            ),
                            child: Row(
                              children: [
                                Expanded(child: PlanCardInfo(plan: plan)),
                                const SizedBox(width: 8),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        border: Border.all(
                                            color: AppColors.t12),
                                      ),
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        icon: Icon(
                                          plan.isFavorite
                                              ? Icons.star
                                              : Icons.star_border,
                                          color: plan.isFavorite
                                              ? Colors.amber
                                              : AppColors.t38,
                                          size: 18,
                                        ),
                                        onPressed: () =>
                                            _toggleFavorite(plan),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        border: Border.all(
                                            color: AppColors.t12),
                                      ),
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        icon: Icon(Icons.edit,
                                            color: AppColors.t70, size: 18),
                                        onPressed: () {
                                          Navigator.of(context)
                                              .push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      WorkoutPlanEditScreen(
                                                          planId: plan.id),
                                                ),
                                              )
                                              .then((_) => _load());
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 6),
                                Icon(Icons.chevron_right,
                                    color: AppColors.t24, size: 22),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                      ),
                    ],
                  );
                  }),
                ),
    );
  }
}