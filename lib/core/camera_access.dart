import 'dart:async';
import 'package:flutter/material.dart';
import 'theme/app_colors.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n.dart';

/// Kamera-Tracking an/aus + Berechtigung.
/// Ohne Kamera läuft jede Übung im manuellen Modus (Reps selbst zählen).
/// Die Einstellung gilt pro Gerät.
class CameraAccess {
  static const _prefKey = 'camera_tracking_enabled';
  static const _askedKey = 'camera_permission_asked';

  /// Läuft gerade die Erststart-Abfrage? Andere Berechtigungs-Dialoge
  /// (z.B. Benachrichtigungen) warten darauf, damit nichts gleichzeitig aufpoppt.
  static Future<void> pending = Future.value();

  static Future<bool> getEnabledPref() async =>
      (await SharedPreferences.getInstance()).getBool(_prefKey) ?? true;

  static Future<void> setEnabledPref(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(_prefKey, v);

  /// Tracking möglich = in der App an UND Kamera erlaubt.
  static Future<bool> canTrack() async =>
      await getEnabledPref() && await Permission.camera.isGranted;

  /// Fragt das System nach der Kamera. true = erlaubt.
  static Future<bool> request() async =>
      (await Permission.camera.request()).isGranted;

  static Future<bool> isPermanentlyDenied() =>
      Permission.camera.isPermanentlyDenied;

  static Future<bool> openSettings() => openAppSettings();

  /// Beim ersten App-Start: kurz erklären, dann Berechtigung anfragen.
  static Future<void> askOnFirstStart(BuildContext context) async {
    final done = Completer<void>();
    pending = done.future;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_askedKey) ?? false) return;
      await prefs.setBool(_askedKey, true);
      if (await Permission.camera.isGranted) return;
      if (!context.mounted) return;

      final allow = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Row(
            children: [
              Icon(Icons.videocam_outlined, color: AppColors.cyan),
              const SizedBox(width: 10),
              Expanded(
                child: Text(t('Kamera erlauben?', 'Allow camera?'),
                    style: TextStyle(color: AppColors.text)),
              ),
            ],
          ),
          content: Text(
            t(
              'Mit der Kamera zählt Workout Hero deine Wiederholungen automatisch. '
                  'Die Bilder werden nur auf deinem Handy ausgewertet – nichts wird aufgenommen oder hochgeladen.\n\n'
                  'Du kannst die App auch ohne Kamera nutzen und deine Wiederholungen selbst eintragen. '
                  'Das lässt sich jederzeit in den Einstellungen ändern.',
              'With the camera, Workout Hero counts your reps automatically. '
                  'Images are processed only on your phone – nothing is recorded or uploaded.\n\n'
                  'You can also use the app without the camera and log your reps yourself. '
                  'You can change this anytime in the settings.',
            ),
            style: TextStyle(color: AppColors.t70, height: 1.35),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Ohne Kamera', 'Without camera'),
                  style: TextStyle(color: AppColors.t54)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Erlauben', 'Allow')),
            ),
          ],
        ),
      );

      if (allow == true) {
        final granted = await request();
        await setEnabledPref(granted);
      } else {
        await setEnabledPref(false);
      }
    } finally {
      done.complete();
    }
  }
}
