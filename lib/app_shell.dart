import 'package:flutter/material.dart';
import 'core/theme/app_colors.dart';
import 'features/gym_mode/presentation/screens/quests_screen.dart';
import 'features/gym_mode/presentation/screens/workout_plans_screen.dart';
import 'features/gym_mode/presentation/screens/main_dashboard_screen.dart';
import 'features/gym_mode/presentation/screens/exercise_select_screen.dart';
import 'features/gym_mode/presentation/screens/profile_screen.dart';
import 'core/l10n.dart';
import 'core/user_prefs_service.dart';
import 'core/widgets/coach_tour.dart';

class AppShell extends StatefulWidget {
  /// true nur direkt nach dem Onboarding eines neuen Accounts
  final bool showTour;
  const AppShell({super.key, this.showTour = false});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _pageController = PageController(initialPage: 2);
  int _currentIndex = 2;

  final _pages = const [
    QuestsScreen(),
    WorkoutPlansScreen(),
    MainDashboardScreen(),
    ExerciseSelectScreen(),
    ProfileScreen(),
  ];

  static const _tourFlag = 'coach_tour_done';
  bool _tour = false;

  @override
  void initState() {
    super.initState();
    TourKeys.replay.addListener(_startTour);
    if (widget.showTour) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!await UserPrefsService.getFlag(_tourFlag) && mounted) _startTour();
      });
    }
  }

  void _startTour() {
    if (mounted) setState(() => _tour = true);
  }

  Future<void> _endTour() async {
    setState(() => _tour = false);
    await UserPrefsService.setFlag(_tourFlag);
    _goTo(2);
  }

  Future<void> _goTo(int page) async {
    if (!_pageController.hasClients) return;
    _pageController.jumpToPage(page);
    setState(() => _currentIndex = page);
  }

  List<CoachStep> get _steps => [
        CoachStep(
          page: 2,
          title: t('Willkommen bei Workout Hero! 💪', 'Welcome to Workout Hero! 💪'),
          text: t('Eine kurze Tour durch die wichtigsten Bereiche – dauert keine 30 Sekunden.',
              'A quick tour of the most important areas – takes less than 30 seconds.'),
        ),
        CoachStep(
          page: 1,
          target: () => rectOfKey(TourKeys.createPlan),
          title: t('Trainingsplan erstellen', 'Create a workout plan'),
          text: t('Tippe auf +, um einen eigenen Plan zu erstellen. Zwei Beispielpläne sind schon drin – zum Ausprobieren oder Anpassen.',
              'Tap + to create your own plan. Two example plans are already included – try them out or adjust them.'),
        ),
        CoachStep(
          page: 0,
          target: () => rectOfKey(TourKeys.firstQuest),
          title: 'Quests',
          text: t('Erledige Wochen- und Monatsquests und sammle XP und Badges.',
              'Complete weekly and monthly quests to earn XP and badges.'),
        ),
        CoachStep(
          page: 3,
          target: () => navItemRect(3, 5),
          title: t('Einzelne Übungen', 'Single exercises'),
          text: t('Starte eine Übung direkt. Vorher wählst du Sätze, Gewicht und ob die Kamera mitzählt.',
              'Start an exercise directly. Beforehand you choose sets, weight and whether the camera counts reps.'),
        ),
        CoachStep(
          page: 4,
          target: () => navItemRect(4, 5),
          title: t('Profil', 'Profile'),
          text: t('Level, Badges, Statistiken und Freunde findest du hier.',
              'Level, badges, stats and friends are here.'),
        ),
        CoachStep(
          page: 2,
          target: () => navItemRect(2, 5),
          title: 'Home',
          text: t('Hier siehst du dein Wochenziel und startest deinen letzten Plan. Viel Spaß beim Training!',
              'Here you see your weekly goal and start your last plan. Have fun training!'),
        ),
      ];

  void _onNavTap(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    TourKeys.replay.removeListener(_startTour);
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      backgroundColor: AppColors.bg,
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
  key: TourKeys.navBar,
  currentIndex: _currentIndex,
  onTap: _onNavTap,
  type: BottomNavigationBarType.fixed,
  backgroundColor: AppColors.surface,
  selectedItemColor: const Color(0xFF8E2DE2),
  unselectedItemColor: AppColors.t38,
  selectedFontSize: 12,
  unselectedFontSize: 12,
  items: [
          BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_outlined), label: 'Quests'),
          BottomNavigationBarItem(
              icon: Icon(Icons.list_alt), label: t('Pläne', 'Plans')),
          BottomNavigationBarItem(
              icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.fitness_center), label: t('Übungen', 'Exercises')),
          BottomNavigationBarItem(
              icon: Icon(Icons.person), label: t('Profil', 'Profile')),
        ],
      ),
    );
    if (!_tour) return scaffold;
    return Stack(
      children: [
        scaffold,
        Positioned.fill(
          child: CoachTourOverlay(
            steps: _steps,
            onPage: _goTo,
            onDone: _endTour,
          ),
        ),
      ],
    );
  }
}