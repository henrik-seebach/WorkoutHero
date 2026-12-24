import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/supabase_kv.dart';
import '../../domain/exercise.dart';
import '../../domain/workout_config.dart';
import '../../../pose_tracking/presentation/screens/camera_preview_screen.dart';
import '../../domain/recent_exercises.dart';
import '../../domain/workout_session.dart';
import '../../domain/set_result.dart';
import '../widgets/exercise_info_dialog.dart';
import '../../../../core/l10n.dart';
import '../../../../core/camera_access.dart';
import '../../domain/exercise_tracking_config.dart';

double _weightStep(double current) {
  if (current % 5 == 0) return 2.5;
  if (current % 2 == 0) return 2;
  return 2.5;
}

class SetConfigScreen extends StatefulWidget {
  final Exercise exercise;
  final WorkoutSession? session;

  const SetConfigScreen({super.key, required this.exercise, this.session});

  @override
  State<SetConfigScreen> createState() => _SetConfigScreenState();
}

class _SetConfigScreenState extends State<SetConfigScreen> {
  int _sets = 3;
  double _weight = 10;
  int _targetReps = 12;
  int _restSeconds = 120;
  bool _loaded = false;
  bool _useCamera = true;
  bool get _canUseCamera => hasTracking(widget.exercise) && !widget.exercise.isTimed;

  @override
  void initState() {
    super.initState();
    _loadLastConfig();
  }

  Future<void> _loadLastConfig() async {
  final prefix = widget.exercise.name;
  final sets = await SupabaseKV.getInt('${prefix}_sets') ?? 3;
  final isBodyweight = widget.exercise.equipmentType == EquipmentType.bodyweight;
  final weight = await SupabaseKV.getDouble('${prefix}_weight') ?? (isBodyweight ? 0 : 10);
  var targetReps = await SupabaseKV.getInt('${prefix}_targetReps') ??
      (widget.exercise.isTimed ? 30 : 12);
  // Zeitübung: alte Rep-Werte (z.B. 12) als zu kurz behandeln
  if (widget.exercise.isTimed && targetReps < 15) targetReps = 30;
  final restSeconds = await SupabaseKV.getInt('${prefix}_restSeconds') ?? 120;
  // Kamera: letzte Wahl für diese Übung, sonst die allgemeine Einstellung
  final useCamera = await SupabaseKV.getBool('${prefix}_useCamera') ??
      await CameraAccess.getEnabledPref();
  if (mounted) {
    setState(() {
      _sets = sets;
      _weight = weight;
      _targetReps = targetReps;
      _restSeconds = restSeconds;
      _useCamera = useCamera;
      _loaded = true;
    });
  }
}

  Future<void> _saveConfig() async {
  final prefix = widget.exercise.name;
  await SupabaseKV.setInt('${prefix}_sets', _sets);
  await SupabaseKV.setDouble('${prefix}_weight', _weight);
  await SupabaseKV.setInt('${prefix}_targetReps', _targetReps);
  await SupabaseKV.setInt('${prefix}_restSeconds', _restSeconds);
  if (_canUseCamera) await SupabaseKV.setBool('${prefix}_useCamera', _useCamera);
}

  Future<void> _editWeightManually() async {
    final controller =
        TextEditingController(text: _weight.toStringAsFixed(1));
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        title: Text(t('Gewicht eingeben', 'Enter weight'),
            style: TextStyle(color: AppColors.text)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: AppColors.text),
          decoration: InputDecoration(
            suffixText: 'kg',
            suffixStyle: TextStyle(color: AppColors.t54),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Abbrechen', 'Cancel')),
          ),
          TextButton(
            onPressed: () {
              final parsed = double.tryParse(
                  controller.text.replaceAll(',', '.'));
              Navigator.pop(ctx, parsed);
            },
            child: Text(t('Übernehmen', 'Apply')),
          ),
        ],
      ),
    );

    if (result != null && result >= 0) {
      setState(() => _weight = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(widget.exercise.label),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => showExerciseInfoDialog(context, widget.exercise),
          ),
        ],
      ),
      body: SafeArea(
  child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        if (widget.session == null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.t12),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.t38, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t('Freies Training — zählt nicht in deine Trainingsplan-Statistiken.', 'Free training — doesn\'t count toward your workout plan stats.'),
                    style: TextStyle(color: AppColors.t38, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
        ],
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                _Stepper(
                  label: t('SÄTZE', 'SETS'),
                  value: '$_sets',
                  onMinus: () => setState(() => _sets = (_sets - 1).clamp(1, 10)),
                  onPlus: () => setState(() => _sets = (_sets + 1).clamp(1, 10)),
                ),
                const SizedBox(height: 16),
                _Stepper(
                  label: widget.exercise.equipmentType == EquipmentType.bodyweight
                      ? t('ZUSATZGEWICHT (kg)', 'EXTRA WEIGHT (kg)')
                      : t('GEWICHT (kg)', 'WEIGHT (kg)'),
                  value: _weight.toStringAsFixed(1),
                  onMinus: () => setState(
                      () => _weight = (_weight - _weightStep(_weight)).clamp(0, 300)),
                  onPlus: () => setState(
                      () => _weight = (_weight + _weightStep(_weight)).clamp(0, 300)),
                  onValueTap: _editWeightManually,
                ),
                const SizedBox(height: 16),
                if (widget.exercise.isTimed)
                  _Stepper(
                    label: t('ZIELZEIT', 'TARGET TIME'),
                    value: formatSeconds(_targetReps),
                    onMinus: () => setState(() => _targetReps =
                        (_targetReps - (_targetReps > 60 ? 15 : 5)).clamp(10, 600)),
                    onPlus: () => setState(() => _targetReps =
                        (_targetReps + (_targetReps >= 60 ? 15 : 5)).clamp(10, 600)),
                  )
                else
                  _Stepper(
                    label: t('ZIEL-WIEDERHOLUNGEN', 'TARGET REPS'),
                    value: '$_targetReps',
                    onMinus: () => setState(
                        () => _targetReps = (_targetReps - 1).clamp(1, 50)),
                    onPlus: () => setState(
                        () => _targetReps = (_targetReps + 1).clamp(1, 50)),
                  ),
                if (_sets > 1) ...[
                  const SizedBox(height: 16),
                  _Stepper(
                    label: t('PAUSE (Sek.)', 'REST (sec.)'),
                    value: '$_restSeconds',
                    onMinus: () => setState(
                        () => _restSeconds = (_restSeconds - 15).clamp(15, 300)),
                    onPlus: () => setState(
                        () => _restSeconds = (_restSeconds + 15).clamp(15, 300)),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_canUseCamera)
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.t12),
            ),
            child: SwitchListTile(
              secondary: Icon(
                  _useCamera ? Icons.videocam_outlined : Icons.videocam_off_outlined,
                  color: _useCamera ? AppColors.cyan : AppColors.t38),
              title: Text(t('Kamera-Tracking', 'Camera tracking'),
                  style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w600)),
              subtitle: Text(
                  _useCamera
                      ? t('Wiederholungen werden automatisch gezählt', 'Reps are counted automatically')
                      : t('Ohne Kamera: Wiederholungen nach dem Satz eintragen', 'Without camera: enter reps after each set'),
                  style: TextStyle(color: AppColors.t54, fontSize: 12)),
              value: _useCamera,
              activeThumbColor: AppColors.purple,
              onChanged: (v) async {
                if (v && !await CameraAccess.canTrack()) {
                  // Kamera erlauben bzw. in den Einstellungen einschalten
                  final granted = await CameraAccess.request();
                  if (!granted) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(
                        content: Text(t('Kamera ist nicht erlaubt. Du kannst sie in den Handy-Einstellungen freigeben.',
                            'Camera access is not allowed. You can enable it in your phone settings.'))));
                    return;
                  }
                  await CameraAccess.setEnabledPref(true);
                }
                if (mounted) setState(() => _useCamera = v);
              },
            ),
          ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 58,
          child: ElevatedButton(
            onPressed: () async {
              await _saveConfig();
              await RecentExercisesService.recordUsage(widget.exercise);
              widget.session?.targetReps[widget.exercise] = _targetReps;
              if (!context.mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CameraPreviewScreen(
                    config: WorkoutConfig(
                      exercise: widget.exercise,
                      sets: _sets,
                      weightKg: _weight,
                      targetReps: _targetReps,
                      restSeconds: _restSeconds,
                      useCamera: _canUseCamera && _useCamera,
                    ),
                    session: widget.session,
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8E2DE2),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(t('Weiter', 'Next'),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ),
      ],
    ),
  ),
),
    );
  }
}

class _Stepper extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback? onValueTap;

  const _Stepper({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.onValueTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.t12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: AppColors.t54, fontSize: 13),
            ),
          ),
          _RoundButton(icon: Icons.remove, onTap: onMinus),
          GestureDetector(
            onTap: onValueTap,
            child: SizedBox(
              width: 56,
              child: Text(
                value,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  decoration:
                      onValueTap != null ? TextDecoration.underline : null,
                  decorationColor: AppColors.t24,
                ),
              ),
            ),
          ),
          _RoundButton(icon: Icons.add, onTap: onPlus),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.t10,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: AppColors.text, size: 18),
        ),
      ),
    );
  }
}
