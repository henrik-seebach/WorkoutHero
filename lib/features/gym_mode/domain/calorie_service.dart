import 'exercise.dart';

/// Kalorienschätzung nach der MET-Methode:
///   kcal/min = MET × 3,5 × Körpergewicht(kg) / 200
/// Die Trainingszeit wird aus den Reps geschätzt. Frauen verbrauchen bei
/// gleichem Gewicht im Schnitt etwas weniger (geringerer Grundumsatz),
/// dafür gibt es einen kleinen Korrekturfaktor. Bleibt eine Schätzung.
class CalorieService {
  static double _metFor(Exercise exercise) {
    // Wadenheben ist Körpergewicht, aber eine kleine Muskelgruppe
    if (exercise == Exercise.calfRaise) return 4.0;
    if (exercise.equipmentType == EquipmentType.bodyweight) return 8.0;
    if (exercise.muscleWeights.any((w) =>
        w.group == MuscleGroup.frontThigh ||
        w.group == MuscleGroup.backThigh ||
        w.group == MuscleGroup.glutes ||
        w.group == MuscleGroup.back)) {
      return 6.0; // große Muskelgruppen
    }
    return 4.0; // kleinere Muskelgruppen
  }

  static double _secondsPerRep(Exercise exercise) {
    if (exercise.equipmentType == EquipmentType.bodyweight) return 2.5;
    return 3.0;
  }

  static double _genderFactor(String? gender) => switch (gender) {
        'Weiblich' => 0.9,
        'Divers' => 0.95,
        _ => 1.0,
      };

  static int estimateCalories({
    required Exercise exercise,
    required int totalReps,
    required double weightKg,
    String? gender,
  }) {
    if (totalReps <= 0 || weightKg <= 0) return 0;
    // Zeitübung (Plank): totalReps enthält die gehaltenen Sekunden, MET ~4
    final minutes = exercise.isTimed
        ? totalReps / 60
        : totalReps * _secondsPerRep(exercise) / 60;
    final met = exercise.isTimed ? 4.0 : _metFor(exercise);
    final kcal = met * 3.5 * weightKg / 200 * minutes *
        _genderFactor(gender);
    return kcal.round();
  }
}
