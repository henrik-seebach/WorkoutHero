import 'package:flutter/material.dart';
import '../../../social/domain/friends_service.dart';
import '../../../social/presentation/screens/friends_screen.dart';
import 'settings_screen.dart';
import 'plan_summary_screen.dart';
import '../../domain/workout_history.dart';
import '../../domain/workout_plan.dart';
import '../../domain/exercise.dart';
import '../../domain/xp_service.dart';
import '../../../pose_tracking/presentation/widgets/level_ring.dart';
import '../../domain/badge_service.dart';
import '../../../../core/l10n.dart';
import '../../../../core/avatar_service.dart';
import '../../../../core/widgets/user_avatar.dart';

enum _ChartPeriod { day, week, month }

class _ChartPoint {
  final int slot;
  final int count;
  _ChartPoint(this.slot, this.count);
}

class _ChartResult {
  final List<_ChartPoint> points;
  final List<String> allLabels;
  _ChartResult(this.points, this.allLabels);
}

class _MuscleShare {
  final MuscleGroup group;
  final double value;
  final double percent;
  _MuscleShare(this.group, this.value, this.percent);
}

const _muscleColors = [
  Color(0xFF8E2DE2),
  Colors.cyanAccent,
  Colors.orange,
  Colors.pinkAccent,
  Colors.lightGreen,
  Colors.amber,
  Colors.blueAccent,
  Colors.redAccent,
  Colors.tealAccent,
  Colors.purpleAccent,
];

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<WorkoutHistoryEntry> _allHistory = [];
  List<WorkoutHistoryEntry> _planHistory = [];
  Map<String, String> _planNames = {};
  bool _loaded = false;
  bool _expanded = false;
  bool _badgesExpanded = false;
  int _friendNotifications = 0;
  String? _avatarUrl;
  String? _username;
  bool _avatarBusy = false;

  Future<void> _loadAvatar() async {
    final url = await AvatarService.myUrl();
    final name = await FriendsService.getMyUsername();
    if (mounted) {
      setState(() {
        _avatarUrl = url;
        _username = name;
      });
    }
  }

  Future<void> _avatarAction(Future<void> Function() action) async {
    setState(() => _avatarBusy = true);
    try {
      await action();
      await _loadAvatar();
    } on NoProfileException {
      _snack(t('Lege zuerst unter Freunde einen Benutzernamen an.',
          'Please create a username under Friends first.'));
    } catch (_) {
      _snack(t('Das hat nicht geklappt. Bitte versuch es nochmal.',
          'That didn\'t work. Please try again.'));
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showAvatarOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF17171F),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: Colors.cyanAccent),
              title: Text(t('Profilbild auswählen', 'Choose profile picture'),
                  style: const TextStyle(color: Colors.white)),
              subtitle: Text(t('Nur deine Freunde sehen dein Bild.', 'Only your friends can see your picture.'),
                  style: const TextStyle(color: Colors.white54, fontSize: 12)),
              onTap: () {
                Navigator.pop(ctx);
                _avatarAction(() async {
                  await AvatarService.pickAndUpload();
                });
              },
            ),
            if (_avatarUrl != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: Text(t('Profilbild entfernen', 'Remove profile picture'),
                    style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  _avatarAction(AvatarService.remove);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadFriendNotifications() async {
    final n = await FriendsService.notificationCount();
    if (mounted) setState(() => _friendNotifications = n);
  }

  /// Sortierung: höchste Stufe zuerst, bei Gleichstand näher am nächsten Rang.
  double _badgeScore(BadgeDef def, BadgeProgress p) {
    const rank = {'Bronze': 1, 'Silber': 2, 'Gold': 3, 'Platin': 4, 'Freigeschaltet': 2};
    final tierScore = (rank[p.currentTier] ?? 0).toDouble();
    final next = p.nextTier;
    final progress = next == null
        ? 1.0
        : (p.currentValue / next.threshold).clamp(0.0, 1.0).toDouble();
    return tierScore * 10 + progress;
  }

  _ChartPeriod _period = _ChartPeriod.week;
  int _totalXp = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _loadAvatar();
    WorkoutHistoryService.version.addListener(_load);
  }

  @override
  void dispose() {
    WorkoutHistoryService.version.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final history = await WorkoutHistoryService.getAll();
    final plans = await WorkoutPlanService.getAll();
    final xp = await XpService.getTotalXp();
    if (mounted) {
      setState(() {
        _allHistory = history;
        _planHistory = history.where((e) => e.planId != null).toList();
        _planNames = {for (final p in plans) p.id: p.name};
        _totalXp = xp;
        _loaded = true;
      });
      _syncPublicProfile();
      _loadFriendNotifications();
    }
  }

  /// Werte, die Freunde sehen, aktuell halten.
  void _syncPublicProfile() {
    final ranked = badgeDefs
        .map((d) => (def: d, progress: d.evaluate(_planHistory)))
        .where((b) => b.progress.currentTier.isNotEmpty)
        .toList()
      ..sort((a, b) => _badgeScore(b.def, b.progress)
          .compareTo(_badgeScore(a.def, a.progress)));
    FriendsService.syncStats(
      level: XpService.levelInfoFor(_totalXp).level,
      streak: _weekStreak(),
      totalWorkouts: _planHistory.length,
      totalReps: _planHistory.fold<int>(0, (sum, e) => sum + e.totalReps),
      topBadges: [
        for (final b in ranked.take(4))
          (id: b.def.id, tier: b.progress.currentTier)
      ],
    );
  }

  String _displayName(WorkoutHistoryEntry entry) =>
      _planNames[entry.planId] ?? entry.planName ?? t('Trainingsplan', 'Workout plan');

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // Minuten -> Stunden -> Tage, je nachdem was passt
  String _formatTotalDuration(Duration d) {
    if (d.inMinutes < 60) return t('${d.inMinutes} Min', '${d.inMinutes} min');
    if (d.inHours < 24) {
      final h = d.inHours;
      final m = d.inMinutes % 60;
      return m > 0 ? t('$h Std $m Min', '$h h $m min') : t('$h Std', '$h h');
    }
    final days = d.inDays;
    final hours = d.inHours % 24;
    return hours > 0 ? t('$days Tage $hours Std', '$days days $hours h') : t('$days Tage', '$days days');
  }

  DateTime _mondayOf(DateTime d) =>
      DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

  _ChartResult _chartData() {
    final now = DateTime.now();
    final weekdayNames = [t('Mo', 'Mon'), t('Di', 'Tue'), t('Mi', 'Wed'), t('Do', 'Thu'), t('Fr', 'Fri'), t('Sa', 'Sat'), t('So', 'Sun')];
    final monthNames = [
      'Jan', 'Feb', t('Mär', 'Mar'), 'Apr', t('Mai', 'May'), 'Jun',
      'Jul', 'Aug', 'Sep', t('Okt', 'Oct'), 'Nov', t('Dez', 'Dec')
    ];

    switch (_period) {
      case _ChartPeriod.day:
        final monday = _mondayOf(now);
        final todayIndex = now.weekday - 1;
        final points = <_ChartPoint>[];
        for (var i = 0; i <= todayIndex; i++) {
          final day = monday.add(Duration(days: i));
          final count = _planHistory
              .where((e) =>
                  e.date.year == day.year &&
                  e.date.month == day.month &&
                  e.date.day == day.day)
              .length;
          points.add(_ChartPoint(i, count));
        }
        return _ChartResult(points, weekdayNames);

      case _ChartPeriod.week:
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
        final ranges = [
          [1, 7],
          [8, 14],
          [15, 21],
          [22, daysInMonth],
        ];
        final currentWeekIndex =
            ranges.indexWhere((r) => now.day >= r[0] && now.day <= r[1]);
        final points = <_ChartPoint>[];
        for (var i = 0; i <= currentWeekIndex; i++) {
          final start = DateTime(now.year, now.month, ranges[i][0]);
          final end = DateTime(now.year, now.month, ranges[i][1])
              .add(const Duration(days: 1));
          final count = _planHistory
              .where((e) => !e.date.isBefore(start) && e.date.isBefore(end))
              .length;
          points.add(_ChartPoint(i, count));
        }
        return _ChartResult(
            points, [t('1. Woche', 'Week 1'), t('2. Woche', 'Week 2'), t('3. Woche', 'Week 3'), t('4. Woche', 'Week 4')]);

      case _ChartPeriod.month:
        final currentMonthIndex = now.month - 1;
        final points = <_ChartPoint>[];
        for (var i = 0; i <= currentMonthIndex; i++) {
          final count = _planHistory
              .where((e) => e.date.year == now.year && e.date.month == i + 1)
              .length;
          points.add(_ChartPoint(i, count));
        }
        return _ChartResult(points, monthNames);
    }
  }

  int _weekStreak() {
    final currentWeekStart = _mondayOf(DateTime.now());
    final currentWeekEnd = currentWeekStart.add(const Duration(days: 7));
    final currentWeekHasWorkout = _planHistory.any(
        (e) => !e.date.isBefore(currentWeekStart) && e.date.isBefore(currentWeekEnd));

    var week = currentWeekHasWorkout
        ? currentWeekStart
        : currentWeekStart.subtract(const Duration(days: 7));
    var streak = 0;
    while (true) {
      final weekEnd = week.add(const Duration(days: 7));
      final hasWorkout = _planHistory
          .any((e) => !e.date.isBefore(week) && e.date.isBefore(weekEnd));
      if (!hasWorkout) break;
      streak++;
      week = week.subtract(const Duration(days: 7));
      if (streak > 104) break;
    }
    return streak;
  }

  // Muskelgruppen-Verteilung über alle absolvierten Übungen
  List<_MuscleShare> _muscleShares() {
  final totals = <MuscleGroup, double>{};
  for (final entry in _planHistory) {
    for (final ex in entry.results.entries) {
      final exercise = ex.key;
      var reps = ex.value.fold<int>(0, (s, r) => s + r.leftReps + r.rightReps);
      if (exercise.isTimed) reps ~/= 3; // Sekunden grob in "Reps" umrechnen
      if (reps == 0 || exercise.muscleWeights.isEmpty) continue;
      for (final mw in exercise.muscleWeights) {
        totals[mw.group] = (totals[mw.group] ?? 0) + reps * mw.weight;
      }
    }
  }
  final sum = totals.values.fold<double>(0, (a, b) => a + b);
  if (sum == 0) return [];
  final result = totals.entries
      .map((e) => _MuscleShare(e.key, e.value, e.value / sum * 100))
      .toList();
  result.sort((a, b) => b.value.compareTo(a.value));
  return result;
}

  @override
  Widget build(BuildContext context) {
    final totalWorkouts = _planHistory.length;
    final totalReps = _planHistory.fold<int>(0, (sum, e) => sum + e.totalReps);
    final totalDuration = _planHistory.fold<Duration>(
        Duration.zero, (sum, e) => sum + e.totalDuration);
    final streak = _weekStreak();
    final levelInfo = XpService.levelInfoFor(_totalXp);
    final muscleShares = _muscleShares();

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Profil', 'Profile')),
        actions: [
          IconButton(
            tooltip: t('Freunde', 'Friends'),
            icon: Badge(
              isLabelVisible: _friendNotifications > 0,
              label: Text('$_friendNotifications'),
              backgroundColor: Colors.redAccent,
              child: const Icon(Icons.group_outlined),
            ),
            onPressed: () async {
              setState(() => _friendNotifications = 0);
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FriendsScreen()),
              );
              _loadFriendNotifications();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 12),
                  Center(
  child: Stack(
    clipBehavior: Clip.none,
    children: [
      LevelRing(
        level: levelInfo.level,
        child: GestureDetector(
          onTap: _avatarBusy ? null : _showAvatarOptions,
          child: Stack(
            alignment: Alignment.center,
            children: [
              UserAvatar(imageUrl: _avatarUrl, name: _username, size: 80),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17171F),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF0D0D12), width: 2),
                  ),
                  child: const Icon(Icons.photo_camera_outlined,
                      color: Colors.white70, size: 14),
                ),
              ),
              if (_avatarBusy)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
            ],
          ),
        ),
      ),
      Positioned(
        right: 8,
        bottom: 8,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF17171F),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFF0D0D12), width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_fire_department,
                  color: Colors.orange, size: 14),
              const SizedBox(width: 2),
              Text('$streak',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    ],
  ),
),
                  const SizedBox(height: 14),
                  Center(
                    child: Column(
                      children: [
                        Text('Level ${levelInfo.level}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18)),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: 160,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: levelInfo.xpIntoLevel /
                                  levelInfo.xpNeededForLevel,
                              minHeight: 6,
                              backgroundColor: Colors.white10,
                              valueColor: const AlwaysStoppedAnimation(
                                  Color(0xFF8E2DE2)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                            '${levelInfo.xpIntoLevel} / ${levelInfo.xpNeededForLevel} XP',
                            style: const TextStyle(
                                color: Colors.white38, fontSize: 10)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                          child: _StatPlaceholder(
                              label: t('TRAININGS', 'WORKOUTS'), value: '$totalWorkouts')),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _StatPlaceholder(
                              label: t('REPS GESAMT', 'TOTAL REPS'), value: '$totalReps')),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _StatPlaceholder(
                              label: t('ZEIT', 'TIME'),
                              value: _formatTotalDuration(totalDuration))),
                    ],
                  ),
                  
                  const SizedBox(height: 28),
                  Text(t('AKTIVITÄT', 'ACTIVITY'),
                      style: TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                          letterSpacing: 1,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  _ActivityChart(
                    data: _chartData(),
                    period: _period,
                    onPeriodChanged: (p) => setState(() => _period = p),
                  ),
                  if (muscleShares.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Text(t('MUSKELGRUPPEN', 'MUSCLE GROUPS'),
                        style: TextStyle(
                            color: Colors.white38,
                            fontSize: 11,
                            letterSpacing: 1,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    _MuscleChart(shares: muscleShares),
                  ],
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Text(t('LETZTE WORKOUTS', 'RECENT WORKOUTS'),
                          style: TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.bold)),
                      const Spacer(),
                      if (_planHistory.length > 1)
                        IconButton(
                          icon: AnimatedRotation(
                            turns: _expanded ? 0.5 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: const Icon(Icons.keyboard_arrow_down,
                                color: Colors.white54),
                          ),
                          onPressed: () =>
                              setState(() => _expanded = !_expanded),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_planHistory.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(t('Noch keine Trainingspläne absolviert.', 'No workout plans completed yet.'),
                          style: TextStyle(color: Colors.white38, fontSize: 13)),
                    )
                  else if (!_expanded)
                    _HistoryCard(
                      entry: _planHistory.first,
                      title: _displayName(_planHistory.first),
                      dateLabel: _formatDate(_planHistory.first.date),
                      durationLabel:
                          _formatDuration(_planHistory.first.totalDuration),
                      onTap: () => _openEntry(_planHistory.first),
                    )
                  else
                    Container(
                      height: 4 * 76,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF17171F),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: ListView.separated(
                        itemCount: _planHistory.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final entry = _planHistory[i];
                          return _HistoryCard(
                            entry: entry,
                            title: _displayName(entry),
                            dateLabel: _formatDate(entry.date),
                            durationLabel:
                                _formatDuration(entry.totalDuration),
                            onTap: () => _openEntry(entry),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      const Text('BADGES',
                          style: TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.bold)),
                      const Spacer(),
                      IconButton(
                        icon: AnimatedRotation(
                          turns: _badgesExpanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: const Icon(Icons.keyboard_arrow_down,
                              color: Colors.white54),
                        ),
                        onPressed: () => setState(
                            () => _badgesExpanded = !_badgesExpanded),
                      ),
                    ],
                  ),
                  Builder(builder: (context) {
                    final planEntries =
                        _allHistory.where((e) => e.planId != null).toList();
                    final ranked = badgeDefs
                        .map((d) => (def: d, progress: d.evaluate(planEntries)))
                        .toList()
                      ..sort((a, b) {
                        final r = _badgeScore(b.def, b.progress)
                            .compareTo(_badgeScore(a.def, a.progress));
                        return r;
                      });
                    final visible =
                        _badgesExpanded ? ranked : ranked.take(8).toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GridView.count(
                          crossAxisCount: 4,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.85,
                          children: [
                            for (final b in visible)
                              _BadgeTile(def: b.def, progress: b.progress),
                          ],
                        ),
                      ],
                    );
                  }),
                ],
              ),
      ),
    );
  }

  void _openEntry(WorkoutHistoryEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlanSummaryScreen.history(
          entry: entry,
          displayName: _displayName(entry),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final WorkoutHistoryEntry entry;
  final String title;
  final String dateLabel;
  final String durationLabel;
  final VoidCallback onTap;

  const _HistoryCard({
    required this.entry,
    required this.title,
    required this.dateLabel,
    required this.durationLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF17171F),
      elevation: 0,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(dateLabel,
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 11)),
                  ],
                ),
              ),
              Text(t('${entry.totalReps} Reps', '${entry.totalReps} reps'),
                  style: const TextStyle(
                      color: Colors.cyanAccent,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
              const SizedBox(width: 10),
              Text(durationLabel,
                  style: const TextStyle(color: Colors.white54, fontSize: 13)),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: Colors.white24, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPlaceholder extends StatelessWidget {
  final String label;
  final String value;

  const _StatPlaceholder({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF17171F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Text(value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  color: Colors.white38, fontSize: 10, letterSpacing: 1)),
        ],
      ),
    );
  }
}

class _ActivityChart extends StatefulWidget {
  final _ChartResult data;
  final _ChartPeriod period;
  final ValueChanged<_ChartPeriod> onPeriodChanged;

  const _ActivityChart({
    required this.data,
    required this.period,
    required this.onPeriodChanged,
  });

  @override
  State<_ActivityChart> createState() => _ActivityChartState();
}

class _ActivityChartState extends State<_ActivityChart> {
  int? _selected;

  String _labelFor(_ChartPeriod p) => switch (p) {
        _ChartPeriod.day => t('Woche', 'Week'),
        _ChartPeriod.week => t('Monat', 'Month'),
        _ChartPeriod.month => t('Jahr', 'Year'),
      };

  @override
  void didUpdateWidget(covariant _ActivityChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.data.points;
    final totalSlots = widget.data.allLabels.length;
    final counts = points.map((p) => p.count).toList();
    final rawMax =
        (counts.isEmpty ? 0 : counts.reduce((a, b) => a > b ? a : b));
    final displayMax = rawMax.isOdd ? rawMax + 1 : (rawMax == 0 ? 2 : rawMax);
    final midVal = displayMax ~/ 2;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => setState(() => _selected = null),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF17171F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: _ChartPeriod.values.map((p) {
                final active = p == widget.period;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => widget.onPeriodChanged(p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color:
                            active ? const Color(0xFF8E2DE2) : Colors.white10,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _labelFor(p),
                        style: TextStyle(
                          color: active ? Colors.white : Colors.white54,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  height: 120,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$displayMax',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 10)),
                      Text('$midVal',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 10)),
                      const Text('0',
                          style:
                              TextStyle(color: Colors.white38, fontSize: 10)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      const h = 120.0;
                      final stepX = totalSlots > 1 ? w / (totalSlots - 1) : w;
                      return GestureDetector(
                        onTapDown: (details) {
                          final index = (details.localPosition.dx / stepX)
                              .round()
                              .clamp(0, totalSlots - 1);
                          if (index < points.length) {
                            setState(() => _selected = index);
                          }
                        },
                        child: SizedBox(
                          width: w,
                          height: h,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              CustomPaint(
                                size: Size(w, h),
                                painter: _LineChartPainter(
                                  points: points,
                                  totalSlots: totalSlots,
                                  maxVal: displayMax,
                                  selected: _selected,
                                ),
                              ),
                              if (_selected != null &&
                                  _selected! < points.length)
                                _buildTooltip(w, h, stepX, displayMax),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 14,
              child: Padding(
                padding: const EdgeInsets.only(left: 30),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final stepX = totalSlots > 1 ? w / (totalSlots - 1) : w;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: List.generate(totalSlots, (i) {
                        final x = stepX * i;
                        if (i == 0) {
                          return Positioned(
                            left: -7,
                            child: Text(
                              widget.data.allLabels[i],
                              style: const TextStyle(
                                  color: Colors.white38, fontSize: 8.5),
                            ),
                          );
                        }
                        if (i == totalSlots - 1) {
                          return Positioned(
                            right: -7,
                            child: Text(
                              widget.data.allLabels[i],
                              style: const TextStyle(
                                  color: Colors.white38, fontSize: 8.5),
                            ),
                          );
                        }
                        return Positioned(
                          left: (x - 20).clamp(0, w - 40),
                          child: SizedBox(
                            width: 40,
                            child: Text(
                              widget.data.allLabels[i],
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.visible,
                              style: const TextStyle(
                                  color: Colors.white38, fontSize: 8.5),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTooltip(double w, double h, double stepX, int maxVal) {
    final i = _selected!;
    final x = stepX * i;
    final count = widget.data.points[i].count;
    const topPad = 6.0, bottomPad = 6.0;
    final y = topPad + (1 - count / maxVal) * (h - topPad - bottomPad);

    return Positioned(
      left: (x - 30).clamp(0, w - 60),
      top: (y - 34).clamp(0.0, h),
      child: GestureDetector(
        onTap: () {},
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF8E2DE2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            t('$count Training${count == 1 ? '' : 's'}', '$count workout${count == 1 ? '' : 's'}'),
            style: const TextStyle(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<_ChartPoint> points;
  final int totalSlots;
  final int maxVal;
  final int? selected;

  _LineChartPainter({
    required this.points,
    required this.totalSlots,
    required this.maxVal,
    this.selected,
  });

  static const _topPad = 6.0;
  static const _bottomPad = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final effectiveHeight = size.height - _topPad - _bottomPad;

    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1;
    for (final frac in [0.0, 0.5, 1.0]) {
      final y = _topPad + frac * effectiveHeight;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.isEmpty) return;

    final stepX = totalSlots > 1 ? size.width / (totalSlots - 1) : size.width;

    Offset offsetFor(_ChartPoint p) {
      final x = stepX * p.slot;
      final y = _topPad + (1 - p.count / maxVal) * effectiveHeight;
      return Offset(x, y);
    }

    final linePaint = Paint()
      ..color = Colors.cyanAccent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    if (points.length >= 2) {
      final path = Path();
      final fillPath = Path();
      for (var i = 0; i < points.length; i++) {
        final o = offsetFor(points[i]);
        if (i == 0) {
          path.moveTo(o.dx, o.dy);
          fillPath.moveTo(o.dx, size.height);
          fillPath.lineTo(o.dx, o.dy);
        } else {
          path.lineTo(o.dx, o.dy);
          fillPath.lineTo(o.dx, o.dy);
        }
      }
      final lastX = offsetFor(points.last).dx;
      fillPath.lineTo(lastX, size.height);
      fillPath.close();

      canvas.drawPath(fillPath, fillPaint);
      canvas.drawPath(path, linePaint);
    }

    for (var i = 0; i < points.length; i++) {
      final o = offsetFor(points[i]);
      final isSelected = i == selected;
      canvas.drawCircle(
        o,
        isSelected ? 6 : 4,
        Paint()..color = isSelected ? Colors.white : Colors.cyanAccent,
      );
      if (isSelected) {
        canvas.drawCircle(
          o,
          6,
          Paint()
            ..color = Colors.cyanAccent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.selected != selected;
}

// Muskelgruppen-Kuchendiagramm, interaktiv
class _MuscleChart extends StatefulWidget {
  final List<_MuscleShare> shares;

  const _MuscleChart({required this.shares});

  @override
  State<_MuscleChart> createState() => _MuscleChartState();
}

class _MuscleChartState extends State<_MuscleChart> {
  int? _selected;

  void _selectAt(Offset localPos, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final vector = localPos - center;
    if (vector.distance > size.shortestSide / 2 + 10) return;
    var angle = vector.direction; // -pi..pi, 0 = rechts (3 Uhr)
    angle = (angle + 3.14159265 / 2) % (2 * 3.14159265); // 0 = oben
    if (angle < 0) angle += 2 * 3.14159265;
    final fraction = angle / (2 * 3.14159265);

    var cumulative = 0.0;
    for (var i = 0; i < widget.shares.length; i++) {
      cumulative += widget.shares[i].percent / 100;
      if (fraction <= cumulative) {
        setState(() => _selected = _selected == i ? null : i);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF17171F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTapDown: (details) =>
                _selectAt(details.localPosition, const Size(120, 120)),
            child: CustomPaint(
              size: const Size(120, 120),
              painter: _PieChartPainter(
                shares: widget.shares,
                selected: _selected,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < widget.shares.length; i++)
                  GestureDetector(
                    onTap: () => setState(
                        () => _selected = _selected == i ? null : i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color:
                                  _muscleColors[i % _muscleColors.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.shares[i].group.label,
                              style: TextStyle(
                                color: _selected == i
                                    ? Colors.white
                                    : Colors.white70,
                                fontWeight: _selected == i
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Text(
                            '${widget.shares[i].percent.toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: _selected == i
                                  ? Colors.white
                                  : Colors.white38,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PieChartPainter extends CustomPainter {
  final List<_MuscleShare> shares;
  final int? selected;

  _PieChartPainter({required this.shares, this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;

    var startAngle = -3.14159265 / 2;
    for (var i = 0; i < shares.length; i++) {
      final sweep = (shares[i].percent / 100) * 2 * 3.14159265;
      final isSelected = i == selected;
      final r = isSelected ? radius + 4 : radius;

      final paint = Paint()
        ..color = _muscleColors[i % _muscleColors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        startAngle,
        sweep,
        true,
        paint,
      );

      if (isSelected) {
        final borderPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r),
          startAngle,
          sweep,
          true,
          borderPaint,
        );
      }

      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) =>
      oldDelegate.shares != shares || oldDelegate.selected != selected;
}

class _BadgeTile extends StatelessWidget {
  final BadgeDef def;
  final BadgeProgress progress;
  const _BadgeTile({required this.def, required this.progress});

  Color _tierColor(String tier) => switch (tier) {
        'Bronze' => const Color(0xFFCD7F32),
        'Silber' => const Color(0xFFC0C0C0),
        'Gold' => const Color(0xFFFFD700),
        'Platin' => Colors.cyanAccent,
        'Freigeschaltet' => Colors.amber,
        _ => Colors.white24,
      };

  @override
  Widget build(BuildContext context) {
    final unlocked = progress.currentTier.isNotEmpty;
    final color = unlocked ? _tierColor(progress.currentTier) : Colors.white24;

    return GestureDetector(
      onTap: () => showDialog(
        context: context,
        builder: (ctx) => _BadgeDetailDialog(def: def, progress: progress, color: color),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF17171F),
              border: Border.all(color: unlocked ? color.withValues(alpha: 0.7) : Colors.white12, width: 2),
            ),
            child: Icon(def.icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
SizedBox(
  height: 24, // Feste Höhe für 2 Zeilen, egal ob Titel kurz oder lang ist
  child: Text(
    def.title,
    textAlign: TextAlign.center,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(color: unlocked ? Colors.white70 : Colors.white38, fontSize: 9),
  ),
),
        ],
      ),
    );
  }
}

class _BadgeDetailDialog extends StatelessWidget {
  final BadgeDef def;
  final BadgeProgress progress;
  final Color color;
  const _BadgeDetailDialog({required this.def, required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    final next = progress.nextTier;
    return AlertDialog(
  backgroundColor: const Color(0xFF17171F),
  actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
  title: Row(
        children: [
          Icon(def.icon, color: color, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text(def.title, style: const TextStyle(color: Colors.white, fontSize: 16))),
        ],
      ),
      content: Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(def.description, style: const TextStyle(color: Colors.white54, fontSize: 12.5)),
    const SizedBox(height: 12),
    if (progress.currentTier.isNotEmpty)
      Text(t('Aktuelle Stufe: ${progress.currentTier}', 'Current tier: ${tierLabel(progress.currentTier)}'),
          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14))
    else
      Text(t('Noch nicht freigeschaltet', 'Not unlocked yet'), style: TextStyle(color: Colors.white54, fontSize: 14)),
   
    const SizedBox(height: 10),
          if (next != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (progress.currentValue / next.threshold).clamp(0, 1).toDouble(),
                minHeight: 8,
                backgroundColor: Colors.white10,
                valueColor: const AlwaysStoppedAnimation(Color(0xFF8E2DE2)),
              ),
            ),
            const SizedBox(height: 6),
            Text(t('${progress.currentValue} / ${next.threshold} — noch ${next.threshold - progress.currentValue} bis ${next.label}', '${progress.currentValue} / ${next.threshold} — ${next.threshold - progress.currentValue} more to ${tierLabel(next.label)}'),
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ] else
            Text(t('Höchste Stufe erreicht!', 'Highest tier reached!'), style: TextStyle(color: Colors.green, fontSize: 13)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t('Schließen', 'Close'))),
      ],
    );
  }
}