import 'package:flutter/material.dart';
import '../../../../core/widgets/coach_tour.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/workout_history.dart';
import '../../domain/xp_service.dart';
import '../../domain/level_up_notifier.dart';
import '../../domain/quest_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/l10n.dart';

class QuestsScreen extends StatefulWidget {
  const QuestsScreen({super.key});

  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  List<WorkoutHistoryEntry> _weekEntries = [];
  List<WorkoutHistoryEntry> _monthEntries = [];
  bool _loaded = false;
  bool _animateBars = true;

  @override
  void initState() {
    super.initState();
    _load();
    WorkoutHistoryService.version.addListener(_load);
  }

  @override
  void dispose() {
    WorkoutHistoryService.version.removeListener(_load);
    super.dispose();
  }

  DateTime _mondayOf(DateTime d) =>
      DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

  String _weekKey() {
    final monday = _mondayOf(DateTime.now());
    return 'w${monday.year}-${monday.month}-${monday.day}';
  }

  String _monthKey() {
    final now = DateTime.now();
    return 'm${now.year}-${now.month}';
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
final alreadySeen = prefs.getBool('quests_intro_seen') ?? false;
if (!alreadySeen) {
  await prefs.setBool('quests_intro_seen', true);
}
    final all = await WorkoutHistoryService.getAll();
    final planEntries = all.where((e) => e.planId != null).toList();

    final monday = _mondayOf(DateTime.now());
    final sunday = monday.add(const Duration(days: 7));
    final weekEntries = planEntries
        .where((e) => !e.date.isBefore(monday) && e.date.isBefore(sunday))
        .toList();

    final now = DateTime.now();
    final monthEntries = planEntries
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .toList();

    final weekKey = _weekKey();
    final monthKey = _monthKey();

    for (final quest in weeklyQuests) {
      final progress = quest.progressFn(weekEntries);
      final done = progress >= quest.target;
      final awardKey = '${weekKey}_${quest.id}';
      if (done && !await XpService.isAwarded(awardKey)) {
        final result = await XpService.addXp(quest.rewardXp);
if (result.leveledUp) LevelUpNotifier.trigger(result.newLevel);
        await XpService.markAwarded(awardKey);
      }
    }
    for (final quest in monthlyQuests) {
      final progress = quest.progressFn(monthEntries);
      final done = progress >= quest.target;
      final awardKey = '${monthKey}_${quest.id}';
      if (done && !await XpService.isAwarded(awardKey)) {
        final result = await XpService.addXp(quest.rewardXp);
if (result.leveledUp) LevelUpNotifier.trigger(result.newLevel);
        await XpService.markAwarded(awardKey);
      }
    }

    if (mounted) {
      setState(() {
        _weekEntries = weekEntries;
        _monthEntries = monthEntries;
        _loaded = true;
        _animateBars = !alreadySeen;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Quests'),
      ),
      body: SafeArea(
        child: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    t('DIESE WOCHE', 'THIS WEEK'),
                    style: TextStyle(
                        color: AppColors.t38,
                        fontSize: 11,
                        letterSpacing: 1,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  for (final (i, quest) in weeklyQuests.indexed) ...[
                    Container(
                      key: i == 0 ? TourKeys.firstQuest : null,
                      child: _QuestCard(
                        quest: quest,
                        progress: quest.progressFn(_weekEntries),
                        animate: _animateBars,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    t('DIESEN MONAT', 'THIS MONTH'),
                    style: TextStyle(
                        color: AppColors.t38,
                        fontSize: 11,
                        letterSpacing: 1,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  for (final quest in monthlyQuests) ...[
                    _QuestCard(
                      quest: quest,
                      progress: quest.progressFn(_monthEntries),
                      animate: _animateBars,
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
      ),
    );
  }
}

class _QuestCard extends StatefulWidget {
  final Quest quest;
  final int progress;
  final bool animate;
  const _QuestCard({
    required this.quest,
    required this.progress,
    required this.animate,
  });
  @override
  State<_QuestCard> createState() => _QuestCardState();
}

class _QuestCardState extends State<_QuestCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final clamped = widget.progress.clamp(0, widget.quest.target);
    final done = clamped >= widget.quest.target;
    final ratio = widget.quest.target == 0 ? 0.0 : clamped / widget.quest.target;

    if (done && !_expanded) {
      return Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _expanded = true),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, color: Colors.amber, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(t('Quest abgeschlossen', 'Quest completed'),
                      style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                ),
                Icon(Icons.keyboard_arrow_down,
                    color: AppColors.t38, size: 20),
              ],
            ),
          ),
        ),
      );
    }

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: done ? () => setState(() => _expanded = false) : null,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: done
                  ? Colors.green.withValues(alpha: 0.5)
                  : AppColors.t12,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    done ? Icons.emoji_events : Icons.emoji_events_outlined,
                    color: done ? Colors.amber : AppColors.t38,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.quest.title,
                      style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                    ),
                  ),
                  Text(
                    widget.quest.reward,
                    style: TextStyle(
                        color: AppColors.cyan,
                        fontWeight: FontWeight.w600,
                        fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: widget.animate ? 0.0 : ratio, end: ratio),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                builder: (context, value, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    backgroundColor: AppColors.t10,
                    valueColor: AlwaysStoppedAnimation(
                      done ? Colors.green : const Color(0xFF8E2DE2),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$clamped / ${widget.quest.target}',
                style: TextStyle(color: AppColors.t54, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}