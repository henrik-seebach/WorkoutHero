import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/user_prefs_service.dart';
import '../../../../app_shell.dart';
import '../../../../core/l10n.dart';

const _experienceOptions = ['Anfänger', 'Fortgeschritten', 'Profi'];
const _goalOptions = ['Muskelaufbau', 'Abnehmen', 'Allgemeine Fitness', 'Kraft steigern'];

class OnboardingScreen extends StatefulWidget {
  final bool isEditing; // true = aus Einstellungen aufgerufen, kehrt zurück statt zu AppShell

  const OnboardingScreen({super.key, this.isEditing = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _heightController = TextEditingController(text: '175');
  final _weightController = TextEditingController(text: '75');
  String _experience = 'Anfänger';
  String _goal = 'Allgemeine Fitness';
  String _gender = 'Männlich';
  int _weeklyGoal = 2;
  bool _weeklyGoalTouched = false; // nutzt Vorschlag je Erfahrung, bis selbst gewählt
  bool _saving = false;
  bool _healthAccepted = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) _loadExisting();
  }

  Future<void> _loadExisting() async {
    final data = await UserPrefsService.getBodyData();
    if (mounted) {
      setState(() {
        if (data['heightCm'] != null) _heightController.text = (data['heightCm'] as double).toStringAsFixed(0);
        if (data['weightKg'] != null) _weightController.text = (data['weightKg'] as double).toStringAsFixed(0);
        if (data['experience'] != null) _experience = data['experience'] as String;
        if (data['goal'] != null) _goal = data['goal'] as String;
        if (data['gender'] != null) _gender = data['gender'] as String;
        _weeklyGoal = data['weeklyGoal'] as int;
        _weeklyGoalTouched = true;
      });
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final height = double.tryParse(_heightController.text.replaceAll(',', '.')) ?? 175;
    final weight = double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 75;

    await UserPrefsService.saveBodyData(
      heightCm: height,
      weightKg: weight,
      experience: _experience,
      goal: _goal,
      gender: _gender,
      weeklyGoal: _weeklyGoal,
    );
    if (!widget.isEditing) {
      await UserPrefsService.setFlag('health_notice_accepted');
    }
    await UserPrefsService.setOnboarded();

    if (!mounted) return;
    if (widget.isEditing) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AppShell(showTour: true)),
      );
    }
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: widget.isEditing
          ? AppBar(backgroundColor: Colors.transparent, title: Text(t('Körperdaten', 'Body data')))
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.isEditing) ...[
                  const SizedBox(height: 12),
                  Text(t('Erzähl uns von dir', 'Tell us about yourself'),
                      style: TextStyle(color: AppColors.text, fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(t('Damit wir deine Werte besser einordnen können.', 'So we can put your stats into context.'),
                      style: TextStyle(color: AppColors.t54, fontSize: 13)),
                  const SizedBox(height: 32),
                ],
                Row(
                  children: [
                    Expanded(child: _NumberField(label: t('Größe (cm)', 'Height (cm)'), controller: _heightController)),
                    const SizedBox(width: 12),
                    Expanded(child: _NumberField(label: t('Gewicht (kg)', 'Weight (kg)'), controller: _weightController)),
                  ],
                ),
                const SizedBox(height: 24),
                Text(t('GESCHLECHT', 'GENDER'), style: TextStyle(color: AppColors.t38, fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: genderOptions.map((g) => _Chip(
                    label: L10n.value(g),
                    active: _gender == g,
                    onTap: () => setState(() => _gender = g),
                  )).toList(),
                ),
                const SizedBox(height: 24),
                Text(t('ERFAHRUNG', 'EXPERIENCE'), style: TextStyle(color: AppColors.t38, fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _experienceOptions.map((e) => _Chip(
                    label: L10n.value(e),
                    active: _experience == e,
                    onTap: () => setState(() {
                      _experience = e;
                      if (!_weeklyGoalTouched) {
                        _weeklyGoal = UserPrefsService.suggestedWeeklyGoal(e);
                      }
                    }),
                  )).toList(),
                ),
                const SizedBox(height: 24),
                Text(t('ZIEL', 'GOAL'), style: TextStyle(color: AppColors.t38, fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _goalOptions.map((g) => _Chip(
                    label: L10n.value(g),
                    active: _goal == g,
                    onTap: () => setState(() => _goal = g),
                  )).toList(),
                ),
                const SizedBox(height: 24),
                Text(t('WOCHENZIEL', 'WEEKLY GOAL'), style: TextStyle(color: AppColors.t38, fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(t('Wie oft willst du pro Woche trainieren?', 'How often do you want to train per week?'),
                    style: TextStyle(color: AppColors.t54, fontSize: 12)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (i) {
                    final n = i + 1;
                    final active = _weeklyGoal == n;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _weeklyGoal = n;
                        _weeklyGoalTouched = true;
                      }),
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active ? const Color(0xFF8E2DE2) : AppColors.surface,
                          border: Border.all(color: active ? Colors.transparent : AppColors.t12),
                        ),
                        child: Text('$n',
                            style: TextStyle(
                                color: active ? Colors.white : AppColors.t70,
                                fontWeight: FontWeight.bold)),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 28),
                if (!widget.isEditing) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.health_and_safety_outlined, color: Colors.orangeAccent, size: 20),
                            SizedBox(width: 8),
                            Text(t('Gesundheitshinweis', 'Health notice'),
                                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t('Workout Hero ersetzt keine ärztliche Beratung. Wenn du Vorerkrankungen, '
                          'Verletzungen oder Beschwerden hast, sprich vor dem Training mit einer Ärztin oder einem Arzt. '
                          'Hör auf deinen Körper und brich bei Schmerzen, Schwindel oder Atemnot sofort ab. '
                          'Kalorienangaben sind nur Schätzungen.', 'Workout Hero is no substitute for medical advice. If you have pre-existing conditions, ' 'injuries or complaints, talk to a doctor before training. ' 'Listen to your body and stop immediately if you feel pain, dizziness or shortness of breath. ' 'Calorie figures are only estimates.'),
                          style: TextStyle(color: AppColors.t70, fontSize: 12.5, height: 1.4),
                        ),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () => setState(() => _healthAccepted = !_healthAccepted),
                          child: Row(
                            children: [
                              Checkbox(
                                value: _healthAccepted,
                                activeColor: const Color(0xFF8E2DE2),
                                onChanged: (v) => setState(() => _healthAccepted = v ?? false),
                              ),
                              Expanded(
                                child: Text(t('Gelesen und verstanden – ich trainiere auf eigene Verantwortung.', 'Read and understood – I train at my own risk.'),
                                    style: TextStyle(color: AppColors.text, fontSize: 13)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _saving || (!widget.isEditing && !_healthAccepted) ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8E2DE2),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _saving
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(widget.isEditing ? t('Speichern', 'Save') : t('Los geht\'s', 'Let\'s go'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  const _NumberField({required this.label, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: AppColors.t38, fontSize: 11)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.t12),
          ),
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: AppColors.text),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFF8E2DE2) : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? Colors.transparent : AppColors.t12),
          ),
          child: Text(label, style: TextStyle(color: active ? Colors.white : AppColors.t70, fontWeight: FontWeight.w600, fontSize: 12.5)),
        ),
      ),
    );
  }
}