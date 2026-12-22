import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_colors.dart';
import 'core/level_up_overlay.dart';
import 'core/auth_gate.dart';
import 'core/l10n.dart';

class AeternaApp extends StatefulWidget {
  const AeternaApp({super.key});

  @override
  State<AeternaApp> createState() => _AeternaAppState();
}

class _AeternaAppState extends State<AeternaApp> {
  final _appKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    L10n.lang.addListener(_rebuildAll);
    ThemeController.isDark.addListener(_rebuildAll);
  }

  @override
  void dispose() {
    L10n.lang.removeListener(_rebuildAll);
    ThemeController.isDark.removeListener(_rebuildAll);
    super.dispose();
  }

  /// Nach Sprach- oder Designwechsel alle Widgets neu zeichnen, ohne die
  /// Navigation zu verlieren (man bleibt z. B. in den Einstellungen).
  void _rebuildAll() {
    final root = _appKey.currentContext;
    if (root == null) return;
    void rebuild(Element el) {
      el.markNeedsBuild();
      el.visitChildren(rebuild);
    }
    (root as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.isDark,
      builder: (context, _, _) => MaterialApp(
        key: _appKey,
        title: 'WorkoutHero',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.current,
        home: const AuthGate(),
        builder: (context, child) =>
            LevelUpOverlayHost(child: child ?? const SizedBox()),
      ),
    );
  }
}
