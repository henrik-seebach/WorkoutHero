# 💪 Workout Hero – Trainingsplaner mit Kamera-Rep-Zähler

> 🚀 Bald im Google Play Store (geschlossener Test läuft) · Android · Deutsch & Englisch

Workout Hero ist ein Trainingsbegleiter mit Gamification: Trainingspläne erstellen, jeden Satz dokumentieren, Fortschritt verfolgen – und auf Wunsch zählt die **Handykamera** die Wiederholungen automatisch per Pose-Tracking. Die Erkennung läuft komplett auf dem Gerät, es wird nichts aufgenommen oder hochgeladen.

<p align="center">
  <img src="docs/screenshots/tracking.jpg" width="200" alt="Kamera zählt Reps">
  <img src="docs/screenshots/dashboard.jpg" width="200" alt="Dashboard">
  <img src="docs/screenshots/profile.jpg" width="200" alt="Profil">
  <img src="docs/screenshots/quests.jpg" width="200" alt="Quests">
</p>

## Features

**Training**
- 📷 **Automatische Rep-Zählung per Pose-Tracking** für fast alle Übungen (Curls, Liegestütze, Squats, Klimmzüge, Dips, Bankdrücken …), beide Arme bzw. Seiten einzeln
- ✋ **Ohne Kamera nutzbar** – Wiederholungen nach dem Satz eintragen (bei Zwei-Seiten-Übungen links/rechts getrennt), mit Satz-Übersicht
- ⏱️ **Zeitübungen** (Plank) mit Timer und Zielzeit
- 📋 **Trainingspläne** erstellen, sortieren, favorisieren – geführter Ablauf mit Countdown, Pause-Funktion und Satzpausen
- ✏️ Reps nach dem Satz korrigieren, **Highscores** pro Übung und Gewicht, **Gewichtsempfehlung**

**Motivation & Fortschritt**
- ⭐ **XP, Level, animierte Avatar-Rahmen** alle 5 Level
- 🏆 **Wochen- und Monatsquests**, über 15 **Badges** mit Stufen (Bronze → Platin)
- 📈 Wochenziel mit Streak, Aktivitätsdiagramm, Muskelgruppen-Verteilung, Kalorienschätzung
- 👥 **Freunde** suchen, Anfragen senden, Level und Badges vergleichen, **Profilbilder** (nur für Freunde sichtbar)
- 🛡️ **Melden & Blockieren** von Nutzern, Nutzungsbedingungen, Moderations-Leitfaden
- 🔔 Erinnerungen an Wochenziel und Streak, **Homescreen-Widget**

**Konto & Datenschutz**
- 🔐 Registrierung mit E-Mail-Bestätigung per Code, Passwort vergessen, E-Mail/Passwort ändern, Konto löschen
- 🌍 Deutsch & Englisch, **Hell- und Dunkelmodus** (folgt dem Handy, umschaltbar ohne Neustart)
- 📄 Datenschutzerklärung, Nutzungsbedingungen und Impressum in der App

<p align="center">
  <img src="docs/screenshots/plan-summary.jpg" width="200" alt="Trainingsplan abgeschlossen">
  <img src="docs/screenshots/muscles.jpg" width="200" alt="Muskelgruppen">
  <img src="docs/screenshots/badge.jpg" width="200" alt="Badge freigeschaltet">
  <img src="docs/screenshots/exercises.jpg" width="200" alt="Übungen">
</p>

## Technik

| Bereich | Umsetzung |
|---|---|
| App | Flutter / Dart, Android |
| Pose-Tracking | Google ML Kit Pose Detection (on-device), Live-Kamerastream |
| Backend | Supabase (Auth, Postgres mit Row Level Security, RPC-Funktionen, Edge Function, privater Storage für Profilbilder) |
| Benachrichtigungen | `flutter_local_notifications` (lokal geplant) |
| Widget | `home_widget` + natives Android-Widget (Kotlin) |
| Mails | Supabase Auth über Gmail-SMTP, Support-Nachrichten per Edge Function |

### Wie die Rep-Zählung funktioniert

1. ML Kit liefert pro Kamerabild die Positionen der Körperpunkte (Schultern, Ellbogen, Hüfte, Knie …).
2. Daraus werden **Gelenkwinkel** berechnet (`pose_math.dart`), z. B. der Ellbogenwinkel bei Curls.
3. Ein `RepCounter` pro Seite erkennt den Wechsel zwischen „oben“ und „unten“. Gegen Fehlerkennungen werden die Winkel geglättet, eine Position muss über **mehrere Frames stabil** sein, und jede Übung hat eigene **Schwellenwerte und Kamera-Perspektive** (frontal/seitlich).

## Projektstruktur

```
lib/
├── core/                  # Supabase, Auth, Lokalisierung, Theme (hell/dunkel), Profilbilder, Benachrichtigungen, Widget, Support
└── features/
    ├── auth/              # Login, Registrierung, Code-Bestätigung, Passwort/E-Mail ändern
    ├── onboarding/        # Körperdaten, Gesundheitshinweis, Einführung
    ├── gym_mode/          # Übungen, Pläne, Sessions, XP, Quests, Badges, Highscores
    ├── pose_tracking/     # Kamera, Pose-Mathe, Rep-Overlay
    ├── social/            # Freunde, Melden & Blockieren
    └── legal/             # Datenschutz, Nutzungsbedingungen, Impressum
```

## Lokal starten

```bash
flutter pub get
flutter run
```

Pose-Tracking braucht ein echtes Android-Gerät mit Kamera.

---

© 2026 Henrik Seebach · Alle Rechte vorbehalten – der Code ist nur zur Ansicht veröffentlicht, siehe [LICENSE](LICENSE).
[Datenschutz](https://henrik-seebach.github.io/WorkoutHero/) · [Privacy](https://henrik-seebach.github.io/WorkoutHero/en.html) · [Nutzungsbedingungen](https://henrik-seebach.github.io/WorkoutHero/nutzungsbedingungen.html) · [Impressum](https://henrik-seebach.github.io/WorkoutHero/impressum.html)
