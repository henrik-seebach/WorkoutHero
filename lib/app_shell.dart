import 'package:flutter/material.dart';
import 'core/theme/app_colors.dart';
import 'features/gym_mode/presentation/screens/quests_screen.dart';
import 'features/gym_mode/presentation/screens/workout_plans_screen.dart';
import 'features/gym_mode/presentation/screens/main_dashboard_screen.dart';
import 'features/gym_mode/presentation/screens/exercise_select_screen.dart';
import 'features/gym_mode/presentation/screens/profile_screen.dart';
import 'core/l10n.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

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

  void _onNavTap(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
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
  }
}