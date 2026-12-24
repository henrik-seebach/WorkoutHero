import 'exercise.dart';

class WorkoutConfig {
  final Exercise exercise;
  final int sets;
  final double weightKg;
  final int targetReps;
  final int restSeconds;
  /// false = ohne Kamera (Reps selbst eintragen)
  final bool useCamera;

  const WorkoutConfig({
    required this.exercise,
    required this.sets,
    required this.weightKg,
    required this.targetReps,
    required this.restSeconds,
    this.useCamera = true,
  });
}