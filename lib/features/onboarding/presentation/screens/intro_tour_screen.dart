import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../app_shell.dart';
import '../../../../core/l10n.dart';

/// Kurze Erklärung nach dem Onboarding. Auch aus den Einstellungen erreichbar.
class IntroTourScreen extends StatefulWidget {
  final bool fromSettings;
  const IntroTourScreen({super.key, this.fromSettings = false});

  @override
  State<IntroTourScreen> createState() => _IntroTourScreenState();
}

class _IntroTourScreenState extends State<IntroTourScreen> {
  final _controller = PageController();
  int _page = 0;

  static List<(IconData, Color, String, String)> get _pages => [
    (
      Icons.camera_alt_outlined,
      AppColors.cyan,
      t('Deine Kamera zählt mit', 'Your camera counts along'),
      t('Workout Hero erkennt deine Bewegungen und zählt deine Wiederholungen automatisch. '
          'Die Auswertung passiert nur auf deinem Handy – es wird nichts aufgenommen oder hochgeladen.', 'Workout Hero recognizes your movements and counts your reps automatically. ' 'Everything is processed on your phone only – nothing is recorded or uploaded.')
    ),
    (
      Icons.phone_android,
      Colors.orangeAccent,
      t('Handy richtig hinstellen', 'Position your phone'),
      t('Stell dein Handy stabil auf, sodass dein ganzer Körper im Bild ist. '
          'Bei jeder Übung zeigt dir das ?-Symbol, ob die Kamera von vorne oder von der Seite filmen sollte.', 'Place your phone steadily so your whole body is in the frame. ' 'For each exercise, the ? icon shows whether the camera should film from the front or the side.')
    ),
    (
      Icons.edit_note,
      AppColors.green,
      t('Wiederholungen korrigieren', 'Correct your reps'),
      t('Mal falsch gezählt? Kein Problem: In der Zusammenfassung nach der Übung tippst du einfach auf einen Satz und passt die Wiederholungen an.', 'Miscounted? No problem: in the summary after the exercise, just tap a set and adjust the reps.')
    ),
    (
      Icons.emoji_events_outlined,
      Colors.amber,
      t('Level, Quests & Freunde', 'Levels, quests & friends'),
      t('Sammle XP, steig im Level auf und schalte neue Rahmen frei. '
          'Erledige Wochen- und Monatsquests, verdiene Badges und vergleiche dich mit deinen Freunden.', 'Earn XP, level up and unlock new frames. ' 'Complete weekly and monthly quests, earn badges and compare yourself with your friends.')
    ),
  ];

  void _finish() {
    if (widget.fromSettings) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AppShell()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages.length - 1;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final (icon, color, title, text) = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color.withValues(alpha: 0.12),
                            border: Border.all(
                                color: color.withValues(alpha: 0.5), width: 2),
                          ),
                          child: Icon(icon, size: 56, color: color),
                        ),
                        const SizedBox(height: 40),
                        Text(title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.text,
                                fontSize: 24,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        Text(text,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.t70,
                                fontSize: 15,
                                height: 1.45)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFF8E2DE2) : AppColors.t24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: last
                            ? _finish
                            : () => _controller.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOut),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8E2DE2),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(last ? t('Los geht\'s', 'Let\'s go') : t('Weiter', 'Next'),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                  ),
                  if (!last) ...[
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: _finish,
                      child: Text(t('Überspringen', 'Skip'),
                          style: TextStyle(color: AppColors.t54)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
