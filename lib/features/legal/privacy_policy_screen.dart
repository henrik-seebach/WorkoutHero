import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/support_service.dart';
import '../../core/l10n.dart';

/// Datenschutzerklärung (Stand Dezember 2026).
/// TODO vor Veröffentlichung: Platzhalter [Vorname Nachname] und [Anschrift]
/// ausfüllen und den Text zusätzlich öffentlich ins Netz stellen
/// (der Play Store verlangt eine öffentliche URL).
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static List<(String, String)> get _sections => [
    (
      t('1. Verantwortlicher', '1. Controller'),
      t('Henrik Seebach\n64295 Darmstadt Berliner Allee 6b\nE-Mail: ${SupportService.supportEmail}\n\n'
          'Für alle Fragen zum Datenschutz kannst du dich jederzeit an diese Adresse wenden.', 'Henrik Seebach\n64295 Darmstadt Berliner Allee 6b\nEmail: ${SupportService.supportEmail}\n\n' 'You can contact this address at any time with any questions about data protection.')
    ),
    (
      t('2. Welche Daten wir verarbeiten', '2. What data we process'),
      t('• Konto: E-Mail-Adresse, Passwort (nur verschlüsselt gespeichert), Benutzername und optional ein Profilbild.\n'
          '• Körperdaten: Größe, Gewicht, Geschlecht, Trainingserfahrung, Trainingsziel und Wochenziel.\n'
          '• Trainingsdaten: Trainingspläne, absolvierte Übungen, Sätze, Wiederholungen, Gewichte, Dauer, '
          'geschätzter Kalorienverbrauch, Highscores, XP, Level, Quests, Badges und Streak.\n'
          '• Soziale Funktionen: Freundschaftsanfragen, Freundschaften und von dir blockierte Nutzer.\n'
          '• Nachrichten: Feedback, Problemmeldungen, Übungsanfragen und Meldungen über andere Nutzer (inkl. gemeldetem Nutzer, Grund und Details), die du uns über die App schickst.\n'
          '• App-Einstellungen: z.B. Sound und Erinnerungen.', '• Account: email address, password (stored encrypted only), username and optionally a profile picture.\n' '• Body data: height, weight, gender, training experience, training goal and weekly goal.\n' '• Training data: workout plans, completed exercises, sets, reps, weights, duration, ' 'estimated calories burned, highscores, XP, level, quests, badges and streak.\n' '• Social features: friend requests, friendships and users you have blocked.\n' '• Messages: feedback, bug reports, exercise requests and reports about other users (incl. the reported user, reason and details) you send us through the app.\n' '• App settings: e.g. sound and reminders.')
    ),
    (
      t('3. Kamera', '3. Camera'),
      t('Die App nutzt die Kamera, um deine Bewegungen zu erkennen und Wiederholungen zu zählen. '
          'Die Auswertung passiert ausschließlich auf deinem Gerät (Google ML Kit, On-Device). '
          'Kamerabilder und Videos werden weder gespeichert noch hochgeladen oder an uns oder Dritte übertragen. '
          'Gespeichert wird nur das Ergebnis, also z.B. die Anzahl der Wiederholungen.', 'The app uses the camera to recognize your movements and count reps. ' 'Processing happens exclusively on your device (Google ML Kit, on-device). ' 'Camera images and videos are neither stored nor uploaded or transmitted to us or third parties. ' 'Only the result is saved, e.g. the number of reps.')
    ),
    (
      t('4. Zwecke und Rechtsgrundlagen', '4. Purposes and legal bases'),
      t('• Bereitstellung der App und deines Kontos (Art. 6 Abs. 1 lit. b DSGVO – Vertrag).\n'
          '• Körper- und Trainingsdaten für Statistiken, Kalorienschätzung und Fortschritt. '
          'Soweit es sich dabei um Gesundheitsdaten handelt, verarbeiten wir sie auf Grundlage deiner '
          'ausdrücklichen Einwilligung (Art. 9 Abs. 2 lit. a DSGVO), die du bei der Eingabe gibst. '
          'Du kannst sie jederzeit widerrufen, indem du die Daten änderst oder dein Konto löschst.\n'
          '• Beantwortung deiner Nachrichten (Art. 6 Abs. 1 lit. b und f DSGVO).', '• Providing the app and your account (Art. 6(1)(b) GDPR – contract).\n' '• Body and training data for statistics, calorie estimates and progress. ' 'Insofar as this is health data, we process it on the basis of your ' 'explicit consent (Art. 9(2)(a) GDPR), which you give when entering it. ' 'You can withdraw it at any time by changing the data or deleting your account.\n' '• Answering your messages (Art. 6(1)(b) and (f) GDPR).')
    ),
    (
      t('5. Was deine Freunde sehen', '5. What your friends see'),
      t('Andere Nutzer können dich über deinen Benutzernamen finden und sehen dabei nur Benutzername und Level. '
          'Nur bestätigte Freunde (und Personen mit offener Freundschaftsanfrage) sehen zusätzlich dein Profilbild, falls vorhanden. Nur bestätigte Freunde sehen außerdem Streak, Anzahl Trainings, Gesamt-Wiederholungen und deine besten Badges. '
          'Bestätigte Freunde können außerdem deine Trainingspläne (Name, Übungen, Tags) sehen und in ihre eigenen Pläne kopieren – das kannst du in den Einstellungen ausschalten. Körperdaten und einzelne Trainings sind für niemanden außer dir sichtbar.', 'Other users can find you by your username and only see your username and level. ' 'Confirmed friends (and people with a pending friend request) also see your profile picture, if you uploaded one. Only confirmed friends additionally see your streak, number of workouts, total reps and your top badges. ' 'Confirmed friends can also see your workout plans (name, exercises, tags) and copy them to their own plans – you can turn this off in the settings. Body data and individual workouts are not visible to anyone but you.')
    ),
    (
      t('6. Speicherort und Dienstleister', '6. Storage location and service providers'),
      t('Deine Daten werden bei Supabase (Supabase Pte. Ltd.) gespeichert, auf Servern in Frankfurt am Main, Deutschland. '
          'Mit Supabase besteht ein Vertrag zur Auftragsverarbeitung. '
          'Die Bewegungserkennung (Google ML Kit) läuft lokal auf deinem Gerät. '
          'Für das Homescreen-Widget werden Streak-Daten lokal auf deinem Gerät gespeichert. '
          'Erinnerungen werden lokal auf deinem Gerät geplant, es wird kein Push-Dienst eines Dritten genutzt. '
          'System-E-Mails (z.B. Bestätigungscode bei der Registrierung oder Code zum Zurücksetzen des Passworts) werden von noreply@workout-hero.de über den E-Mail-Dienst Resend (Plus Five Five, Inc., USA) über Server in der EU (Irland) versendet. Dabei werden deine E-Mail-Adresse und der Inhalt der E-Mail an Resend übermittelt. Mit Resend besteht ein Vertrag zur Auftragsverarbeitung einschließlich EU-Standardvertragsklauseln. '
          'Nachrichten, die du uns über die App schickst (Feedback, Problemmeldungen, Übungswünsche), werden an unser Support-Postfach bei Google (Gmail) weitergeleitet. '
          'Dabei werden deine E-Mail-Adresse, dein Benutzername und der Inhalt der Nachricht an Google übermittelt.', 'Your data is stored with Supabase (Supabase Pte. Ltd.) on servers in Frankfurt am Main, Germany. ' 'A data processing agreement is in place with Supabase. ' 'Motion detection (Google ML Kit) runs locally on your device. ' 'For the home screen widget, streak data is stored locally on your device. ' 'Reminders are scheduled locally on your device; no third-party push service is used. ' 'System emails (e.g. the sign-up confirmation code or the password reset code) are sent from noreply@workout-hero.de via the email service Resend (Plus Five Five, Inc., USA) using servers in the EU (Ireland). Your email address and the email content are transmitted to Resend in the process. A data processing agreement including EU standard contractual clauses is in place with Resend. ' 'Messages you send us through the app (feedback, bug reports, exercise requests) are forwarded to our support inbox at Google (Gmail). ' 'Your email address, username and the message content are transmitted to Google in the process.')
    ),
    (
      t('7. Speicherdauer', '7. Retention period'),
      t('Wir speichern deine Daten, solange dein Konto besteht. '
          'Wenn du dein Konto löschst, werden alle Konto-, Körper- und Trainingsdaten sofort und endgültig gelöscht. '
          'Nachrichten an den Support werden dabei anonymisiert.', 'We store your data as long as your account exists. ' 'If you delete your account, all account, body and training data is deleted immediately and permanently. ' 'Messages to support are anonymized in the process.')
    ),
    (
      t('8. Deine Rechte', '8. Your rights'),
      t('Du hast das Recht auf Auskunft, Berichtigung, Löschung, Einschränkung der Verarbeitung, '
          'Datenübertragbarkeit und Widerspruch sowie das Recht, erteilte Einwilligungen jederzeit zu widerrufen. '
          'Dein Konto und alle Daten kannst du direkt in der App unter Einstellungen → Konto löschen entfernen. '
          'Außerdem kannst du dich bei einer Datenschutz-Aufsichtsbehörde beschweren, '
          'z.B. beim Hessischen Beauftragten für Datenschutz und Informationsfreiheit.', 'You have the right to access, rectification, erasure, restriction of processing, ' 'data portability and objection, as well as the right to withdraw consent at any time. ' 'You can delete your account and all data directly in the app under Settings → Delete account. ' 'You can also lodge a complaint with a data protection supervisory authority, ' 'e.g. the Hessian Commissioner for Data Protection and Freedom of Information.')
    ),
    (
      t('9. Kinder', '9. Children'),
      t('Die App richtet sich an Personen ab 16 Jahren.', 'The app is intended for people aged 16 and over.')
    ),
    (
      t('10. Änderungen', '10. Changes'),
      t('Wir passen diese Datenschutzerklärung an, wenn sich die App ändert. '
          'Die aktuelle Version findest du immer in der App.', 'We update this privacy policy when the app changes. ' 'You can always find the current version in the app.')
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Datenschutz', 'Privacy')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Text(t('Datenschutzerklärung', 'Privacy policy'),
                style: TextStyle(
                    color: AppColors.text,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(t('Stand: Dezember 2026', 'Last updated: December 2026'),
                style: TextStyle(color: AppColors.t38, fontSize: 12)),
            const SizedBox(height: 20),
            for (final (title, body) in _sections) ...[
              Text(title,
                  style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
              const SizedBox(height: 6),
              Text(body,
                  style: TextStyle(
                      color: AppColors.t70, fontSize: 13.5, height: 1.45)),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}
