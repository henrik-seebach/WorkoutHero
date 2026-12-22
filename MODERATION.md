# Moderation (Meldungen bearbeiten)

Meldungen aus der App kommen als E-Mail mit dem Betreff
`[Workout Hero] ⚠️ NUTZER GEMELDET` an workoutherosupport@gmail.com.
In der Mail stehen gemeldeter Benutzername, Nutzer-ID und Profilbild-Pfad.
Ziel: Meldungen innerhalb von 48 Stunden prüfen.

## Profilbild entfernen

1. Supabase Dashboard → **Storage** → Bucket `avatars` → Ordner mit der Nutzer-ID → Datei löschen.
2. Supabase Dashboard → **SQL Editor**:
   ```sql
   update public.profiles set avatar_path = null where id = '<NUTZER-ID>';
   ```

## Benutzernamen zurücksetzen

```sql
update public.profiles
set username = 'user_' || substr(id::text, 1, 8)
where id = '<NUTZER-ID>';
```

## Konto sperren

Supabase Dashboard → **Authentication** → **Users** → Nutzer suchen → **Ban user**.
Bei schweren oder wiederholten Verstößen das Konto löschen.

## Missbrauchsdarstellungen von Kindern (CSAE)

Bild **nicht herunterladen und nicht weiterleiten**. Sofort Profilbild löschen,
Konto sperren und den Fall melden, z. B. bei der Online-Wache der Polizei
oder bei jugendschutz.net (Hinweis-Formular). Nutzer-ID und Zeitpunkt notieren.

## Ergebnis festhalten

In der Tabelle `user_messages` die Meldung auf `handled = true` setzen.
