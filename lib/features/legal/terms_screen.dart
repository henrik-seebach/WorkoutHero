import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/l10n.dart';
import '../../core/supabase_kv.dart';
import '../../core/theme/app_colors.dart';

/// Nutzungsbedingungen (Stand Dezember 2026). Öffentliche Fassung:
/// docs/nutzungsbedingungen.html
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static List<(String, String)> get sections => [
        (
          t('1. Geltungsbereich', '1. Scope'),
          t('Diese Bedingungen gelten für die Nutzung der App Workout Hero. Anbieter ist Henrik Seebach (siehe Impressum).',
              'These terms apply to the use of the Workout Hero app. The provider is Henrik Seebach (see legal notice).')
        ),
        (
          t('2. Konto', '2. Account'),
          t('Du musst mindestens 16 Jahre alt sein. Halte deine Zugangsdaten geheim. Pro Person ist ein Konto vorgesehen.',
              'You must be at least 16 years old. Keep your login details secret. One account per person.')
        ),
        (
          t('3. Gesundheit', '3. Health'),
          t('Workout Hero ist keine medizinische App und ersetzt keine ärztliche Beratung. Du trainierst auf eigene Verantwortung. Sprich bei Vorerkrankungen oder Beschwerden vor dem Training mit einem Arzt.',
              'Workout Hero is not a medical app and does not replace medical advice. You train at your own risk. If you have health conditions or complaints, talk to a doctor before training.')
        ),
        (
          t('4. Deine Inhalte (Benutzername und Profilbild)', '4. Your content (username and profile picture)'),
          t('Dein Benutzername und dein Profilbild sind für andere Nutzer sichtbar. Verboten sind insbesondere:\n'
                  '• Nacktheit, sexuelle oder anzügliche Inhalte\n'
                  '• jede Form von sexueller Ausbeutung oder Missbrauch von Kindern – solche Inhalte melden wir den Behörden\n'
                  '• Gewalt, Hass, Diskriminierung, Beleidigung oder Belästigung\n'
                  '• Bilder anderer Personen ohne deren Erlaubnis und Inhalte, an denen du keine Rechte hast\n'
                  '• sonstige rechtswidrige Inhalte, Werbung oder Spam\n'
                  'Du behältst die Rechte an deinen Inhalten. Du erlaubst uns nur, sie zu speichern und anderen Nutzern im Rahmen der App anzuzeigen.',
              'Your username and profile picture are visible to other users. In particular, the following are prohibited:\n'
                  '• nudity, sexual or suggestive content\n'
                  '• any form of child sexual abuse or exploitation – we report such content to the authorities\n'
                  '• violence, hate, discrimination, insults or harassment\n'
                  '• pictures of other people without their permission and content you have no rights to\n'
                  '• any other illegal content, advertising or spam\n'
                  'You keep the rights to your content. You only allow us to store it and show it to other users within the app.')
        ),
        (
          t('5. Melden und Blockieren', '5. Reporting and blocking'),
          t('Du kannst andere Nutzer in der App melden und blockieren (Freundesliste: lange drücken, oder im Profil über das Menü oben rechts). Wir prüfen Meldungen zeitnah und entfernen Inhalte, die gegen diese Bedingungen verstoßen. Bei Verstößen können wir Konten sperren oder löschen.',
              'You can report and block other users in the app (friends list: long-press, or via the menu in the top right of a profile). We review reports promptly and remove content that violates these terms. In case of violations we may suspend or delete accounts.')
        ),
        (
          t('6. Verfügbarkeit und Haftung', '6. Availability and liability'),
          t('Die App ist kostenlos. Wir bemühen uns um einen störungsfreien Betrieb, können ihn aber nicht garantieren. Wir haften unbeschränkt bei Vorsatz und grober Fahrlässigkeit sowie bei Verletzung von Leben, Körper oder Gesundheit, im Übrigen nur nach den gesetzlichen Vorschriften.',
              'The app is free. We try to keep it running smoothly but cannot guarantee it. We are liable without limitation for intent and gross negligence and for injury to life, body or health, otherwise only in accordance with statutory provisions.')
        ),
        (
          t('7. Kündigung', '7. Termination'),
          t('Du kannst dein Konto jederzeit in den Einstellungen löschen.',
              'You can delete your account at any time in the settings.')
        ),
        (
          t('8. Änderungen und Kontakt', '8. Changes and contact'),
          t('Wir können diese Bedingungen anpassen und informieren dich bei wesentlichen Änderungen in der App. Es gilt deutsches Recht. Kontakt: workoutherosupport@gmail.com',
              'We may update these terms and will inform you in the app about significant changes. German law applies. Contact: workoutherosupport@gmail.com')
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Nutzungsbedingungen', 'Terms of use')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Text(t('Nutzungsbedingungen', 'Terms of use'),
                style: TextStyle(
                    color: AppColors.text, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(t('Stand: Dezember 2026', 'Last updated: December 2026'),
                style: TextStyle(color: AppColors.t38, fontSize: 12)),
            const SizedBox(height: 20),
            for (final (title, body) in sections) ...[
              Text(title,
                  style: TextStyle(
                      color: AppColors.text, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 6),
              Text(body,
                  style: TextStyle(color: AppColors.t70, fontSize: 13.5, height: 1.45)),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}

/// Stellt sicher, dass die Nutzungsbedingungen akzeptiert wurden,
/// bevor jemand Inhalte (Profilbild) hochlädt.
class TermsGate {
  static const version = 1;
  static const _key = 'terms_accepted_version';

  static Future<bool> isAccepted() async {
    final meta = Supabase.instance.client.auth.currentUser?.userMetadata;
    if ((meta?['terms_version'] as num?)?.toInt() == version) return true;
    return (await SupabaseKV.getInt(_key) ?? 0) >= version;
  }

  static Future<void> markAccepted() => SupabaseKV.setInt(_key, version);

  static Future<bool> ensureAccepted(BuildContext context) async {
    if (await isAccepted()) return true;
    if (!context.mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(t('Nutzungsbedingungen', 'Terms of use'),
            style: TextStyle(color: AppColors.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t('Dein Profilbild ist für deine Freunde sichtbar. Bitte akzeptiere vorher unsere Nutzungsbedingungen. Keine Nacktheit, Gewalt, Hass oder Bilder anderer Personen ohne Erlaubnis.',
                  'Your profile picture is visible to your friends. Please accept our terms of use first. No nudity, violence, hate or pictures of other people without permission.'),
              style: TextStyle(color: AppColors.t70),
            ),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute(builder: (_) => const TermsScreen())),
              child: Text(t('Nutzungsbedingungen lesen', 'Read terms of use')),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Abbrechen', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Akzeptieren', 'Accept'))),
        ],
      ),
    );
    if (ok != true) return false;
    await markAccepted();
    return true;
  }
}
