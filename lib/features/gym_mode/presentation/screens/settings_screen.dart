import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/user_prefs_service.dart';
import '../../../../core/auth_gate.dart';
import '../../../../core/home_widget_service.dart';
import '../../../../core/support_service.dart';
import '../../../../core/notification_service.dart';
import '../../../../core/camera_access.dart';
import '../../../auth/presentation/screens/change_email_screen.dart';
import '../../../auth/presentation/screens/change_password_screen.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../legal/privacy_policy_screen.dart';
import '../../../legal/impressum_screen.dart';
import '../../../onboarding/presentation/screens/intro_tour_screen.dart';
import '../../../../core/l10n.dart';
import '../../../../core/avatar_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  bool _soundEnabled = true;
  bool _reminders = true;
  bool _cameraTracking = true;
  bool _awaitingCameraSettings = false;
  bool _deleting = false;
  Map<String, dynamic> _bodyData = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    final sound = await UserPrefsService.getSoundEnabled();
    final reminders = await UserPrefsService.getRemindersEnabled();
    final camera = await CameraAccess.canTrack();
    final body = await UserPrefsService.getBodyData();
    if (mounted) {
      setState(() {
        _soundEnabled = sound;
        _reminders = reminders;
        _cameraTracking = camera;
        _bodyData = body;
        _loaded = true;
      });
    }
  }

  Future<void> _toggleSound(bool value) async {
    await UserPrefsService.setSoundEnabled(value);
    setState(() => _soundEnabled = value);
  }

  Future<void> _toggleReminders(bool value) async {
    if (value) {
      final ok = await NotificationService.requestPermission();
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                  t('Benachrichtigungen sind blockiert. Erlaube sie in den Handy-Einstellungen.', 'Notifications are blocked. Allow them in your phone settings.'))));
        }
        return;
      }
    } else {
      await NotificationService.cancelAll();
    }
    await UserPrefsService.setRemindersEnabled(value);
    setState(() => _reminders = value);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Zurück aus den Handy-Einstellungen → Kamera-Status neu prüfen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    () async {
      // Kam der Nutzer aus den Handy-Einstellungen und hat die Kamera erlaubt → Tracking an
      if (_awaitingCameraSettings && await Permission.camera.isGranted) {
        await CameraAccess.setEnabledPref(true);
      }
      _awaitingCameraSettings = false;
      final v = await CameraAccess.canTrack();
      if (mounted) setState(() => _cameraTracking = v);
    }();
  }

  Future<void> _toggleCamera(bool value) async {
    if (!value) {
      await CameraAccess.setEnabledPref(false);
      setState(() => _cameraTracking = false);
      return;
    }
    var granted = await CameraAccess.request();
    if (!granted && await CameraAccess.isPermanentlyDenied() && mounted) {
      // Android fragt nicht mehr nach → Nutzer muss es in den Handy-Einstellungen erlauben
      final open = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF17171F),
          title: Text(t('Kamera blockiert', 'Camera blocked'),
              style: const TextStyle(color: Colors.white)),
          content: Text(
            t('Die Kamera ist für Workout Hero gesperrt. Erlaube sie in den Handy-Einstellungen unter Berechtigungen → Kamera.',
                'The camera is blocked for Workout Hero. Allow it in your phone settings under Permissions → Camera.'),
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t('Abbrechen', 'Cancel'))),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(t('Einstellungen öffnen', 'Open settings'))),
          ],
        ),
      );
      if (open == true) {
        _awaitingCameraSettings = true;
        await CameraAccess.openSettings();
      }
      return; // Status wird beim nächsten Öffnen der Einstellungen neu geprüft
    }
    await CameraAccess.setEnabledPref(granted);
    if (mounted) setState(() => _cameraTracking = granted);
  }

  Future<void> _goToLogin() async {
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  Future<void> _deleteAccount() async {
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: const Color(0xFF17171F),
          title: Text(t('Konto löschen?', 'Delete account?'),
              style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('Dein Konto und alle Daten (Pläne, Trainings, XP, Badges, Freunde) werden endgültig gelöscht. '
                  'Das kann nicht rückgängig gemacht werden.', 'Your account and all data (plans, workouts, XP, badges, friends) will be permanently deleted. ' 'This cannot be undone.'),
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                Text(t('Tippe LÖSCHEN zur Bestätigung:', 'Type DELETE to confirm:'),
                    style: TextStyle(color: Colors.white54, fontSize: 12)),
                TextField(
                  controller: ctrl,
                  onChanged: (_) => setD(() {}),
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t('Abbrechen', 'Cancel'))),
            TextButton(
              onPressed: ctrl.text.trim().toUpperCase() == t('LÖSCHEN', 'DELETE')
                  ? () => Navigator.pop(ctx, true)
                  : null,
              child: Text(t('Endgültig löschen', 'Delete permanently'),
                  style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    setState(() => _deleting = true);
    try {
      await AvatarService.deleteAllMine();
      await Supabase.instance.client.rpc('delete_my_account');
      await NotificationService.cancelAll();
      await HomeWidgetService.clear();
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {} // Session ist nach dem Löschen ungültig
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('Dein Konto wurde gelöscht.', 'Your account has been deleted.'))));
      await _goToLogin();
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('Löschen fehlgeschlagen. Bitte versuch es später nochmal.', 'Deletion failed. Please try again later.'))));
    }
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF17171F),
        title: Text(t('Sprache', 'Language'), style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (code, name) in const [('de', 'Deutsch'), ('en', 'English')])
              ListTile(
                title: Text(name, style: const TextStyle(color: Colors.white)),
                trailing: L10n.lang.value == code
                    ? const Icon(Icons.check, color: Colors.cyanAccent)
                    : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  if (L10n.lang.value == code) return;
                  await L10n.set(code);
                  // Oberfläche neu aufbauen (wie nach dem Login), damit alle Texte wechseln
                  await _goToLogin();
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _editSingleValue({
    required String title,
    required String suffix,
    required double? currentValue,
    required Future<void> Function(double) onSave,
  }) async {
    final controller = TextEditingController(text: currentValue?.toStringAsFixed(0) ?? '');
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF17171F),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(suffixText: suffix, suffixStyle: const TextStyle(color: Colors.white54)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('Abbrechen', 'Cancel'))),
          TextButton(
            onPressed: () {
              final parsed = double.tryParse(controller.text.replaceAll(',', '.'));
              Navigator.pop(ctx, parsed);
            },
            child: Text(t('Speichern', 'Save')),
          ),
        ],
      ),
    );
    if (result != null && result > 0) {
      await onSave(result);
      _load();
    }
  }

  void _editHeight() => _editSingleValue(
        title: t('Größe', 'Height'),
        suffix: 'cm',
        currentValue: _bodyData['heightCm'] as double?,
        onSave: UserPrefsService.setHeight,
      );

  void _editWeight() => _editSingleValue(
        title: t('Gewicht', 'Weight'),
        suffix: 'kg',
        currentValue: _bodyData['weightKg'] as double?,
        onSave: UserPrefsService.setWeight,
      );

  Future<void> _editGender() async {
    final current = _bodyData['gender'] as String?;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: const Color(0xFF17171F),
        title: Text(t('Geschlecht', 'Gender'), style: TextStyle(color: Colors.white)),
        children: [
          for (final g in genderOptions)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, g),
              child: Row(
                children: [
                  Expanded(child: Text(L10n.value(g), style: const TextStyle(color: Colors.white))),
                  if (g == current) const Icon(Icons.check, color: Colors.cyanAccent, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
    if (result != null) {
      await UserPrefsService.setGender(result);
      _load();
    }
  }

  Future<void> _editWeeklyGoal() async {
    var selected = _bodyData['weeklyGoal'] as int? ?? UserPrefsService.defaultWeeklyGoal;
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF17171F),
          title: Text(t('Wochenziel', 'Weekly goal'), style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(t('Trainings pro Woche', 'Workouts per week'), style: TextStyle(color: Colors.white54, fontSize: 12)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () => setDialogState(() => selected = (selected - 1).clamp(1, 7)),
                    icon: const Icon(Icons.remove, color: Colors.white),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text('$selected',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    onPressed: () => setDialogState(() => selected = (selected + 1).clamp(1, 7)),
                    icon: const Icon(Icons.add, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('Abbrechen', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, selected), child: Text(t('Speichern', 'Save'))),
          ],
        ),
      ),
    );
    if (result != null) {
      await UserPrefsService.setWeeklyGoal(result);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Einstellungen', 'Settings')),
      ),
      body: SafeArea(
        child: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(t('KONTO', 'ACCOUNT'),
                      style: TextStyle(color: Colors.white38, fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF17171F),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _EditableInfoRow(
                          label: t('E-Mail', 'Email'),
                          value: user?.email ?? t('Unbekannt', 'Unknown'),
                          onEdit: () async {
                            final changed = await Navigator.of(context).push<bool>(
                                MaterialPageRoute(builder: (_) => const ChangeEmailScreen()));
                            if (changed == true && mounted) setState(() {});
                          },
                        ),
                        const Divider(color: Colors.white12, height: 24),
                        _EditableInfoRow(
                          label: t('Passwort', 'Password'),
                          value: '••••••••',
                          onEdit: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const ChangePasswordScreen())),
                        ),
                        const Divider(color: Colors.white12, height: 24),
                        _EditableInfoRow(
                          label: t('Größe', 'Height'),
                          value: _bodyData['heightCm'] != null
                              ? '${(_bodyData['heightCm'] as double).toStringAsFixed(0)} cm'
                              : '—',
                          onEdit: _editHeight,
                        ),
                        const SizedBox(height: 10),
                        _EditableInfoRow(
                          label: t('Gewicht', 'Weight'),
                          value: _bodyData['weightKg'] != null
                              ? '${(_bodyData['weightKg'] as double).toStringAsFixed(0)} kg'
                              : '—',
                          onEdit: _editWeight,
                        ),
                        const SizedBox(height: 10),
                        _EditableInfoRow(
                          label: t('Geschlecht', 'Gender'),
                          value: L10n.value(_bodyData['gender'] as String?),
                          onEdit: _editGender,
                        ),
                        const SizedBox(height: 10),
                        _EditableInfoRow(
                          label: t('Wochenziel', 'Weekly goal'),
                          value: t('${_bodyData['weeklyGoal'] ?? UserPrefsService.defaultWeeklyGoal}× pro Woche', '${_bodyData['weeklyGoal'] ?? UserPrefsService.defaultWeeklyGoal}× per week'),
                          onEdit: _editWeeklyGoal,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text('APP',
                      style: TextStyle(color: Colors.white38, fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  // Material statt Container, damit ListTile-Klickeffekte sichtbar sind
                  Material(
                    color: const Color(0xFF17171F),
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Colors.white12),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.language, color: Colors.white70),
                          title: Text(t('Sprache', 'Language'), style: TextStyle(color: Colors.white)),
                          trailing: Text(t('Deutsch', 'English'), style: TextStyle(color: Colors.white38)),
                          onTap: _showLanguageDialog,
                        ),
                        const Divider(color: Colors.white12, height: 1),
                        SwitchListTile(
                          secondary: const Icon(Icons.volume_up_outlined, color: Colors.white70),
                          title: const Text('Sounds', style: TextStyle(color: Colors.white)),
                          value: _soundEnabled,
                          activeThumbColor: const Color(0xFF8E2DE2),
                          onChanged: _toggleSound,
                        ),
                        const Divider(color: Colors.white12, height: 1),
                        SwitchListTile(
                          secondary: const Icon(Icons.videocam_outlined, color: Colors.white70),
                          title: Text(t('Kamera-Tracking', 'Camera tracking'), style: const TextStyle(color: Colors.white)),
                          subtitle: Text(
                              _cameraTracking
                                  ? t('Wiederholungen automatisch zählen', 'Count reps automatically')
                                  : t('Aus – Reps selbst eintragen', 'Off – log reps yourself'),
                              style: const TextStyle(color: Colors.white38, fontSize: 12)),
                          value: _cameraTracking,
                          activeThumbColor: const Color(0xFF8E2DE2),
                          onChanged: _toggleCamera,
                        ),
                        const Divider(color: Colors.white12, height: 1),
                        SwitchListTile(
                          secondary: const Icon(Icons.notifications_none, color: Colors.white70),
                          title: Text(t('Erinnerungen', 'Reminders'), style: TextStyle(color: Colors.white)),
                          subtitle: Text(t('Wochenziel & Streak', 'Weekly goal & streak'), style: TextStyle(color: Colors.white38, fontSize: 12)),
                          value: _reminders,
                          activeThumbColor: const Color(0xFF8E2DE2),
                          onChanged: _toggleReminders,
                        ),
                        const Divider(color: Colors.white12, height: 1),
                        ListTile(
                          leading: const Icon(Icons.school_outlined, color: Colors.white70),
                          title: Text(t('App-Einführung', 'App introduction'), style: TextStyle(color: Colors.white)),
                          trailing: const Icon(Icons.chevron_right, color: Colors.white38),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const IntroTourScreen(fromSettings: true))),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text('SUPPORT',
                      style: TextStyle(color: Colors.white38, fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  // Material statt Container, damit ListTile-Klickeffekte sichtbar sind
                  Material(
                    color: const Color(0xFF17171F),
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Colors.white12),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.chat_bubble_outline, color: Colors.white70),
                          title: Text(t('Feedback senden', 'Send feedback'), style: TextStyle(color: Colors.white)),
                          subtitle: Text(t('Ideen, Lob oder Kritik', 'Ideas, praise or criticism'), style: TextStyle(color: Colors.white38, fontSize: 12)),
                          onTap: () => SupportService.showMessageDialog(
                            context,
                            type: 'feedback',
                            title: 'Feedback',
                            hint: t('Was können wir besser machen?', 'What can we do better?'),
                          ),
                        ),
                        const Divider(color: Colors.white12, height: 1),
                        ListTile(
                          leading: const Icon(Icons.bug_report_outlined, color: Colors.white70),
                          title: Text(t('Problem melden', 'Report a problem'), style: TextStyle(color: Colors.white)),
                          subtitle: Text(t('Etwas funktioniert nicht?', 'Something not working?'), style: TextStyle(color: Colors.white38, fontSize: 12)),
                          onTap: () => SupportService.showMessageDialog(
                            context,
                            type: 'bug',
                            title: t('Problem melden', 'Report a problem'),
                            intro: t('Beschreib kurz, was passiert ist und bei welcher Übung bzw. welchem Bildschirm.', 'Briefly describe what happened and on which exercise or screen.'),
                            hint: t('z.B. Squats werden nicht gezählt, wenn …', 'e.g. squats aren\'t counted when …'),
                          ),
                        ),
                        const Divider(color: Colors.white12, height: 1),
                        ListTile(
                          leading: const Icon(Icons.mail_outline, color: Colors.white70),
                          title: Text(t('Kontakt', 'Contact'), style: TextStyle(color: Colors.white)),
                          subtitle: const Text(SupportService.supportEmail, style: TextStyle(color: Colors.white38, fontSize: 12)),
                          trailing: const Icon(Icons.copy, color: Colors.white38, size: 18),
                          onTap: () => SupportService.copyEmail(context),
                        ),
                        const Divider(color: Colors.white12, height: 1),
                        ListTile(
                          leading: const Icon(Icons.privacy_tip_outlined, color: Colors.white70),
                          title: Text(t('Datenschutz', 'Privacy'), style: TextStyle(color: Colors.white)),
                          trailing: const Icon(Icons.chevron_right, color: Colors.white38),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const PrivacyPolicyScreen())),
                        ),
                        const Divider(color: Colors.white12, height: 1),
                        ListTile(
                          leading: const Icon(Icons.info_outline, color: Colors.white70),
                          title: Text(t('Impressum', 'Legal notice'), style: const TextStyle(color: Colors.white)),
                          trailing: const Icon(Icons.chevron_right, color: Colors.white38),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const ImpressumScreen())),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Center(
                    child: Text('Workout Hero · Version ${SupportService.appVersion}',
                        style: TextStyle(color: Colors.white24, fontSize: 11)),
                  ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await HomeWidgetService.clear();
                        await NotificationService.cancelAll();
                        await Supabase.instance.client.auth.signOut();
                        await _goToLogin();
                      },
                      icon: const Icon(Icons.logout, color: Colors.redAccent),
                      label: Text(t('Abmelden', 'Log out'), style: TextStyle(color: Colors.redAccent)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.redAccent),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton.icon(
                      onPressed: _deleting ? null : _deleteAccount,
                      icon: _deleting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.delete_forever_outlined,
                              color: Colors.white38, size: 18),
                      label: Text(t('Konto löschen', 'Delete account'),
                          style: TextStyle(color: Colors.white38)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
      ),
    );
  }
}

class _EditableInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onEdit;
  const _EditableInfoRow({required this.label, required this.value, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 12)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(20),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.edit_outlined, color: Colors.white38, size: 16),
          ),
        ),
      ],
    );
  }
}