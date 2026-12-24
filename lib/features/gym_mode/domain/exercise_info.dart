import 'exercise.dart';
import '../../../core/l10n.dart';

class ExerciseInfo {
  final String howTo;
  final String? equipmentNote;
  final String positioningTip;
  final List<String> demoImages;

  const ExerciseInfo({
    required this.howTo,
    this.equipmentNote,
    required this.positioningTip,
    this.demoImages = const [],
  });
}

/// Übungsbilder (Start-/Endposition, Ansicht wie für die Kamera):
/// `assets/exercise_images/<übung_in_snake_case>_<n>.png`
List<String> demoImagesFor(Exercise e) {
  final base = e.name.replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
  final count = switch (e) {
    Exercise.plank => 1,
    Exercise.burpees => 4,
    _ => 2,
  };
  return [for (var i = 1; i <= count; i++) 'assets/exercise_images/${base}_$i.png'];
}

Map<Exercise, ExerciseInfo> get exerciseInfoMap => {
  Exercise.bicepCurls: ExerciseInfo(
    howTo:
        t('Oberarm ruhig am Körper halten, Unterarm zur Schulter beugen, dann langsam wieder strecken. Kein Schwung aus den Schultern.', 'Keep your upper arm still at your side, curl your forearm to your shoulder, then lower slowly. No swinging from the shoulders.'),
    equipmentNote: t('Kurzhanteln (eine pro Hand) oder eine Langhantel.', 'Dumbbells (one per hand) or a barbell.'),
    positioningTip:
        t('Handy hochkant auf Hüfthöhe, frontal vor dir, ca. 2 m Abstand. Beide Arme von Schulter bis Hand im Bild. Jeder Arm wird einzeln gezählt.', 'Phone upright at hip height, facing you, about 2 m away. Both arms visible from shoulder to hand. Each arm is counted separately.'),
  ),
  Exercise.tricepExtension: ExerciseInfo(
    howTo:
        t('Oberarm senkrecht neben dem Kopf halten, Unterarm hinter dem Kopf absenken und wieder strecken.', 'Hold your upper arm vertically next to your head, lower your forearm behind your head and extend again.'),
    equipmentNote: t('Eine Kurzhantel oder ein Kabelzug-Griff.', 'A dumbbell or a cable handle.'),
    positioningTip:
        t('Stell dich seitlich zur Kamera, ca. 2 m Abstand. Der Arm, der zur Kamera zeigt, muss von Schulter bis Hand sichtbar sein, auch oben über dem Kopf.', 'Stand side-on to the camera, about 2 m away. The arm facing the camera must be visible from shoulder to hand, including overhead.'),
  ),
  Exercise.pushups: ExerciseInfo(
  howTo:
      t('Körper in einer geraden Linie halten, Brust bis knapp über den Boden absenken, dann kraftvoll hochdrücken.', 'Keep your body in a straight line, lower your chest to just above the floor, then push up powerfully.'),
  equipmentNote: null,
  positioningTip:
      t('Handy frontal vor dir auf den Boden stellen, ca. 1–1,5 m Abstand. Schultern, Ellbogen und Hände müssen im Bild sein. Ein Rep zählt, wenn die Arme deutlich gebeugt und wieder gestreckt sind.', 'Place the phone on the floor in front of you, about 1–1.5 m away. Shoulders, elbows and hands must be in the frame. A rep counts when your arms are clearly bent and extended again.'),
),
  Exercise.benchPress: ExerciseInfo(
    howTo:
        t('Rückenlage auf der Bank, Hantel kontrolliert zur Brust absenken, dann nach oben drücken bis die Arme fast gestreckt sind.', 'Lie on the bench, lower the bar to your chest under control, then press up until your arms are almost straight.'),
    equipmentNote: t('Langhantel mit Bank, oder Kurzhanteln.', 'Barbell with bench, or dumbbells.'),
    positioningTip:
        t('Handy seitlich neben die Bank auf Brusthöhe, ca. 2 m Abstand. Der Arm zur Kamera muss von Schulter bis Hand sichtbar sein.', 'Phone to the side of the bench at chest height, about 2 m away. The arm facing the camera must be visible from shoulder to hand.'),
  ),
  Exercise.chestFly: ExerciseInfo(
    howTo:
        t('Arme mit leicht gebeugten Ellbogen seitlich öffnen und wieder vor der Brust zusammenführen.', 'Open your arms to the sides with slightly bent elbows and bring them back together in front of your chest.'),
    equipmentNote: t('Kabelzug-Maschine oder Butterfly-Maschine.', 'Cable machine or butterfly machine.'),
    positioningTip: t('Frontal zur Kamera, ca. 2 m Abstand, Oberkörper und beide ausgebreiteten Arme komplett im Bild. Arme weit öffnen und vor der Brust zusammenführen.', 'Face the camera, about 2 m away, upper body and both outstretched arms fully in the frame. Open your arms wide and bring them together in front of your chest.'),
  ),
  Exercise.pullUps: ExerciseInfo(
    howTo:
        t('Am Klimmzugstab hängen, Körper hochziehen bis das Kinn über der Stange ist, dann kontrolliert absenken.', 'Hang from the pull-up bar, pull yourself up until your chin is over the bar, then lower under control.'),
    equipmentNote: null,
    positioningTip:
        t('Handy frontal vor die Stange auf den Boden stellen, leicht nach oben gekippt, ca. 2–3 m Abstand. Oberkörper und Arme bis zu den Händen an der Stange im Bild.', 'Place the phone on the floor in front of the bar, tilted slightly upward, about 2–3 m away. Upper body and arms up to your hands on the bar in the frame.'),
  ),
  Exercise.latPulldown: ExerciseInfo(
    howTo:
        t('Griff von oben zur Brust ziehen, Schulterblätter zusammenziehen, dann kontrolliert zurückführen.', 'Pull the bar down to your chest, squeeze your shoulder blades together, then return under control.'),
    equipmentNote: t('Lat-Zug-Maschine mit Kabelzug.', 'Lat pulldown cable machine.'),
    positioningTip: t('Handy frontal vor dir auf Brusthöhe, ca. 2 m Abstand. Oberkörper und Arme bis zum Griff oben im Bild.', 'Phone in front of you at chest height, about 2 m away. Upper body and arms up to the bar in the frame.'),
  ),
  Exercise.barbellRow: ExerciseInfo(
    howTo:
        t('Oberkörper vorgebeugt, Langhantel zum Bauch ziehen, Ellbogen nah am Körper führen.', 'Bend your upper body forward, pull the barbell to your stomach, keep your elbows close to your body.'),
    equipmentNote: t('Langhantel.', 'Barbell.'),
    positioningTip: t('Stell dich seitlich zur Kamera, ca. 2 m Abstand, Handy auf Hüfthöhe. Oberkörper und der Arm zur Kamera müssen sichtbar sein.', 'Stand side-on to the camera, about 2 m away, phone at hip height. Upper body and the arm facing the camera must be visible.'),
  ),
  Exercise.deadlift: ExerciseInfo(
    howTo:
        t('Rücken gerade halten, Hantel vom Boden durch Strecken der Hüfte und Knie hochziehen.', 'Keep your back straight, lift the bar off the floor by extending your hips and knees.'),
    equipmentNote: t('Langhantel.', 'Barbell.'),
    positioningTip:
        t('Stell dich seitlich zur Kamera, ca. 2,5–3 m Abstand. Ganzer Körper von Schulter bis Knie im Bild. Gezählt wird die Hüftbewegung.', 'Stand side-on to the camera, about 2.5–3 m away. Whole body from shoulder to knee in the frame. The hip movement is counted.'),
  ),
  Exercise.squats: ExerciseInfo(
    howTo:
        t('Füße schulterbreit, Hüfte nach hinten unten absenken bis Oberschenkel parallel zum Boden, dann hochdrücken.', 'Feet shoulder-width apart, lower your hips back and down until your thighs are parallel to the floor, then push up.'),
    equipmentNote: t('Optional: Langhantel oder Kurzhanteln für Zusatzgewicht.', 'Optional: barbell or dumbbells for extra weight.'),
    positioningTip:
        t('Stell dich seitlich zur Kamera, ca. 2,5 m Abstand, Handy auf Hüfthöhe. Hüfte, Knie und Füße müssen im Bild sein. Frontal funktioniert die Erkennung nicht.', 'Stand side-on to the camera, about 2.5 m away, phone at hip height. Hips, knees and feet must be in the frame. Detection doesn\'t work from the front.'),
  ),
  Exercise.legPress: ExerciseInfo(
    howTo:
        t('Füße auf der Plattform, Beine strecken, dann kontrolliert wieder beugen.', 'Feet on the platform, extend your legs, then bend them again under control.'),
    equipmentNote: t('Beinpresse-Maschine.', 'Leg press machine.'),
    positioningTip: t('Handy seitlich neben die Maschine, ca. 2 m Abstand. Hüfte, Knie und Füße im Bild.', 'Phone to the side of the machine, about 2 m away. Hips, knees and feet in the frame.'),
  ),
  Exercise.legExtension: ExerciseInfo(
    howTo:
        t('Unterschenkel gegen den Widerstand strecken, dann kontrolliert absenken.', 'Extend your lower legs against the resistance, then lower under control.'),
    equipmentNote: t('Beinstrecker-Maschine.', 'Leg extension machine.'),
    positioningTip: t('Handy seitlich neben die Maschine, ca. 2 m Abstand. Oberschenkel, Knie und Unterschenkel im Bild. Ein Rep zählt beim Zurückgehen in die Startposition.', 'Phone to the side of the machine, about 2 m away. Thigh, knee and lower leg in the frame. A rep counts when you return to the starting position.'),
  ),
  Exercise.legCurl: ExerciseInfo(
    howTo:
        t('Unterschenkel gegen den Widerstand zum Gesäß beugen, dann kontrolliert strecken.', 'Curl your lower legs toward your glutes against the resistance, then extend under control.'),
    equipmentNote: t('Beinbeuger-Maschine.', 'Leg curl machine.'),
    positioningTip: t('Handy seitlich neben die Maschine, ca. 2 m Abstand. Hüfte, Knie und Füße im Bild.', 'Phone to the side of the machine, about 2 m away. Hips, knees and feet in the frame.'),
  ),
  Exercise.calfRaise: ExerciseInfo(
    howTo: t('Auf die Fußballen stellen, Fersen anheben, dann absenken.', 'Stand on the balls of your feet, raise your heels, then lower.'),
    equipmentNote: t('Optional: Kurzhanteln oder Wadenmaschine.', 'Optional: dumbbells or calf raise machine.'),
    positioningTip: t('Handy seitlich auf den Boden, ca. 1,5 m Abstand. Knie, Knöchel und Fußspitze müssen gut sichtbar sein. Die Bewegung ist klein, daher langsam und vollständig ausführen.', 'Phone on the floor to the side, about 1.5 m away. Knee, ankle and toes must be clearly visible. The movement is small, so perform it slowly and fully.'),
  ),
  Exercise.gluteBridge: ExerciseInfo(
    howTo:
        t('Rückenlage, Füße aufgestellt, Hüfte nach oben drücken bis Körper eine Linie bildet, dann absenken.', 'Lie on your back, feet planted, push your hips up until your body forms a line, then lower.'),
    equipmentNote: null,
    positioningTip: t('Handy seitlich auf den Boden, ca. 2 m Abstand. Schultern, Hüfte und Knie im Bild. Ein Rep zählt beim Absenken der Hüfte.', 'Phone on the floor to the side, about 2 m away. Shoulders, hips and knees in the frame. A rep counts when you lower your hips.'),
  ),
  Exercise.shoulderPress: ExerciseInfo(
    howTo:
        t('Hanteln auf Schulterhöhe starten, nach oben über den Kopf drücken, dann kontrolliert absenken.', 'Start with the dumbbells at shoulder height, press them overhead, then lower under control.'),
    equipmentNote: t('Kurzhanteln oder Langhantel.', 'Dumbbells or barbell.'),
    positioningTip: t('Frontal zur Kamera, ca. 2 m Abstand, Handy auf Brusthöhe. Arme müssen auch gestreckt über dem Kopf komplett im Bild sein.', 'Face the camera, about 2 m away, phone at chest height. Your arms must be fully in the frame even when extended overhead.'),
  ),
  Exercise.overheadPress: ExerciseInfo(
    howTo:
        t('Langhantel von Schulterhöhe über den Kopf drücken, Arme fast strecken, dann absenken.', 'Press the barbell from shoulder height overhead, arms almost straight, then lower.'),
    equipmentNote: t('Langhantel.', 'Barbell.'),
    positioningTip: t('Frontal zur Kamera, ca. 2 m Abstand, Handy auf Brusthöhe. Arme und Hantel müssen auch über dem Kopf komplett im Bild sein.', 'Face the camera, about 2 m away, phone at chest height. Arms and barbell must be fully in the frame even overhead.'),
  ),
  Exercise.dips: ExerciseInfo(
    howTo:
        t('An Barren oder Bank abstützen, Körper absenken bis Ellbogen ca. 90°, dann hochdrücken.', 'Support yourself on parallel bars or a bench, lower your body until your elbows are at about 90°, then push up.'),
    equipmentNote: t('Optional: Zusatzgewicht per Gewichtsgurt.', 'Optional: extra weight with a dip belt.'),
    positioningTip: t('Seitlich zur Kamera, ca. 2 m Abstand. Schulter, Ellbogen und Hand der Kamera-Seite im Bild.', 'Side-on to the camera, about 2 m away. Shoulder, elbow and hand on the camera side in the frame.'),
  ),
  Exercise.plank: ExerciseInfo(
    howTo:
        t('Unterarmstütz, Körper von Kopf bis Ferse in einer geraden Linie halten, Position über die Zeit halten.', 'Forearm plank, keep your body in a straight line from head to heels, hold the position for the time.'),
    equipmentNote: null,
    positioningTip: t('Die Plank läuft auf Zeit: Starte den Satz, halte die Position und der Timer läuft. Wenn du deine Zielzeit erreichst, ertönt ein Ton.', 'The plank is time-based: start the set, hold the position and the timer runs. When you reach your target time, you\'ll hear a sound.'),
  ),
  Exercise.mountainClimbers: ExerciseInfo(
    howTo:
        t('Aus dem Liegestütz die Knie abwechselnd schnell zur Brust ziehen.', 'From a push-up position, quickly pull your knees to your chest alternately.'),
    equipmentNote: null,
    positioningTip: t('Handy seitlich auf den Boden, ca. 2 m Abstand. Ganzer Körper von Schulter bis Füße im Bild. Jedes Knie wird einzeln gezählt.', 'Phone on the floor to the side, about 2 m away. Whole body from shoulders to feet in the frame. Each knee is counted separately.'),
  ),
  Exercise.burpees: ExerciseInfo(
    howTo:
        t('Aus dem Stand in die Liegestützposition fallen, Liegestütz, dann explosiv hochspringen.', 'From standing, drop into a push-up position, do a push-up, then jump up explosively.'),
    equipmentNote: null,
    positioningTip:
        t('Für Burpees gibt es noch kein automatisches Zählen. Beende den Satz selbst und trag deine Reps danach ein.', 'There is no automatic counting for burpees yet. Finish the set yourself and enter your reps afterwards.'),
  ),
};

ExerciseInfo infoFor(Exercise exercise) =>
    exerciseInfoMap[exercise] ??
    ExerciseInfo(
      howTo:
          t('Führe die Übung in einer kontrollierten Bewegung aus, ohne Schwung zu holen.', 'Perform the exercise in a controlled movement without swinging.'),
      equipmentNote: null,
      positioningTip:
          t('Stell das Handy so auf, dass dein ganzer Körper bzw. die relevanten Körperteile sichtbar sind.', 'Place the phone so your whole body or the relevant body parts are visible.'),
    );