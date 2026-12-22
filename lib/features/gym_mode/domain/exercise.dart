import '../../../core/l10n.dart';
enum MuscleGroup {
  biceps,
  triceps,
  chest,
  back,
  shoulders,
  abs,
  frontThigh,
  backThigh,
  glutes,
  calves,
}

enum EquipmentType { bodyweight, freeWeight, machine }

class MuscleWeight {
  final MuscleGroup group;
  final double weight; // relatives Gewicht, muss pro Übung nicht auf 1.0 summieren
  const MuscleWeight(this.group, this.weight);
}

enum Exercise {
  bicepCurls(
    'Bicep Curls',
    [MuscleWeight(MuscleGroup.biceps, 1.0)],
    EquipmentType.freeWeight,
  ),
  tricepExtension(
    'Tricep Extension',
    [MuscleWeight(MuscleGroup.triceps, 1.0)],
    EquipmentType.freeWeight,
  ),
  pushups(
    'Push-ups',
    [
      MuscleWeight(MuscleGroup.chest, 0.55),
      MuscleWeight(MuscleGroup.triceps, 0.25),
      MuscleWeight(MuscleGroup.shoulders, 0.20),
    ],
    EquipmentType.bodyweight,
  ),
  benchPress(
    'Bench Press',
    [
      MuscleWeight(MuscleGroup.chest, 0.6),
      MuscleWeight(MuscleGroup.triceps, 0.25),
      MuscleWeight(MuscleGroup.shoulders, 0.15),
    ],
    EquipmentType.freeWeight,
  ),
  chestFly(
    'Chest Fly',
    [MuscleWeight(MuscleGroup.chest, 1.0)],
    EquipmentType.machine,
  ),
  pullUps(
    'Pull-ups',
    [
      MuscleWeight(MuscleGroup.back, 0.7),
      MuscleWeight(MuscleGroup.biceps, 0.3),
    ],
    EquipmentType.bodyweight,
  ),
  latPulldown(
    'Lat Pulldown',
    [
      MuscleWeight(MuscleGroup.back, 0.7),
      MuscleWeight(MuscleGroup.biceps, 0.3),
    ],
    EquipmentType.machine,
  ),
  barbellRow(
    'Barbell Row',
    [
      MuscleWeight(MuscleGroup.back, 0.75),
      MuscleWeight(MuscleGroup.biceps, 0.25),
    ],
    EquipmentType.freeWeight,
  ),
  deadlift(
    'Deadlift',
    [
      MuscleWeight(MuscleGroup.back, 0.4),
      MuscleWeight(MuscleGroup.backThigh, 0.35),
      MuscleWeight(MuscleGroup.glutes, 0.25),
    ],
    EquipmentType.freeWeight,
  ),
  squats(
    'Squats',
    [
      MuscleWeight(MuscleGroup.frontThigh, 0.5),
      MuscleWeight(MuscleGroup.glutes, 0.3),
      MuscleWeight(MuscleGroup.backThigh, 0.2),
    ],
    EquipmentType.freeWeight,
  ),
  legPress(
    'Leg Press',
    [
      MuscleWeight(MuscleGroup.frontThigh, 0.65),
      MuscleWeight(MuscleGroup.glutes, 0.35),
    ],
    EquipmentType.machine,
  ),
  legExtension(
    'Leg Extension',
    [MuscleWeight(MuscleGroup.frontThigh, 1.0)],
    EquipmentType.machine,
  ),
  legCurl(
    'Leg Curl',
    [MuscleWeight(MuscleGroup.backThigh, 1.0)],
    EquipmentType.machine,
  ),
  calfRaise(
    'Calf Raise',
    [MuscleWeight(MuscleGroup.calves, 1.0)],
    EquipmentType.bodyweight,
  ),
  gluteBridge(
    'Glute Bridge',
    [
      MuscleWeight(MuscleGroup.glutes, 0.7),
      MuscleWeight(MuscleGroup.backThigh, 0.3),
    ],
    EquipmentType.bodyweight,
  ),
  shoulderPress(
    'Shoulder Press',
    [MuscleWeight(MuscleGroup.shoulders, 1.0)],
    EquipmentType.freeWeight,
  ),
  overheadPress(
    'Overhead Press',
    [
      MuscleWeight(MuscleGroup.shoulders, 0.7),
      MuscleWeight(MuscleGroup.triceps, 0.3),
    ],
    EquipmentType.freeWeight,
  ),
  dips(
    'Dips',
    [
      MuscleWeight(MuscleGroup.triceps, 0.55),
      MuscleWeight(MuscleGroup.chest, 0.45),
    ],
    EquipmentType.bodyweight,
  ),
  plank(
    'Plank',
    [MuscleWeight(MuscleGroup.abs, 1.0)],
    EquipmentType.bodyweight,
  ),
  mountainClimbers(
    'Mountain Climbers',
    [
      MuscleWeight(MuscleGroup.abs, 0.65),
      MuscleWeight(MuscleGroup.shoulders, 0.35),
    ],
    EquipmentType.bodyweight,
  ),
  burpees(
    'Burpees',
    [
      MuscleWeight(MuscleGroup.frontThigh, 0.35),
      MuscleWeight(MuscleGroup.chest, 0.35),
      MuscleWeight(MuscleGroup.abs, 0.3),
    ],
    EquipmentType.bodyweight,
  );

  final String label;
  final List<MuscleWeight> muscleWeights;
  final EquipmentType equipmentType;

  const Exercise(this.label, this.muscleWeights, this.equipmentType);

  // Rückwärtskompatibel: alte Stellen im Code, die nur die Liste der
  // betroffenen Muskelgruppen brauchen (ohne Gewichtung), funktionieren weiter.
  List<MuscleGroup> get muscleGroups =>
      muscleWeights.map((w) => w.group).toList();

  static const _available = {
  Exercise.bicepCurls,
  Exercise.tricepExtension,
  Exercise.pushups,
  Exercise.benchPress,
  Exercise.chestFly,
  Exercise.pullUps,
  Exercise.latPulldown,
  Exercise.barbellRow,
  Exercise.deadlift,
  Exercise.squats,
  Exercise.legPress,
  Exercise.legExtension,
  Exercise.legCurl,
  Exercise.calfRaise,
  Exercise.gluteBridge,
  Exercise.shoulderPress,
  Exercise.overheadPress,
  Exercise.dips,
  Exercise.plank,
  Exercise.mountainClimbers,
  Exercise.burpees,
};

  bool get isAvailable => _available.contains(this);

  /// Zeitübung: Es zählt die gehaltene Zeit (Sekunden) statt Wiederholungen.
  /// Die Sekunden werden in SetResult.leftReps gespeichert, das Ziel in targetReps.
  bool get isTimed => this == Exercise.plank;

  String get description =>
      isAvailable ? t('Beide Arme, unabhängig gezählt', 'Both arms, counted separately') : t('Bald verfügbar', 'Coming soon');
}

extension MuscleGroupLabel on MuscleGroup {
  String get label => switch (this) {
        MuscleGroup.biceps => t('Bizeps', 'Biceps'),
        MuscleGroup.triceps => t('Trizeps', 'Triceps'),
        MuscleGroup.chest => t('Brust', 'Chest'),
        MuscleGroup.back => t('Rücken', 'Back'),
        MuscleGroup.shoulders => t('Schultern', 'Shoulders'),
        MuscleGroup.abs => t('Bauch', 'Abs'),
        MuscleGroup.frontThigh => t('Oberschenkel vorne', 'Front thighs'),
        MuscleGroup.backThigh => t('Oberschenkel hinten', 'Back thighs'),
        MuscleGroup.glutes => t('Gesäß', 'Glutes'),
        MuscleGroup.calves => t('Waden', 'Calves'),
      };
}