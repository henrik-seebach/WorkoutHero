import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../widgets/pose_painter.dart';
import '../widgets/rep_counter_overlay.dart';
import '../../../gym_mode/presentation/widgets/workout_stats_bar.dart';
import '../../domain/pose_math.dart';
import '../../../gym_mode/domain/rep_counter.dart';
import '../../../gym_mode/domain/workout_config.dart';
import '../../../gym_mode/domain/set_result.dart';
import '../../../gym_mode/domain/exercise_tracking_config.dart';
import '../../../gym_mode/domain/workout_session.dart';
import '../../../gym_mode/presentation/screens/workout_summary_screen.dart';
import '../../../gym_mode/presentation/screens/plan_summary_screen.dart';
import '../../../../core/user_prefs_service.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../gym_mode/domain/exercise.dart';
import '../../../gym_mode/presentation/widgets/exercise_info_dialog.dart';
import '../../../../core/camera_access.dart';
import '../../../../core/l10n.dart';

enum _WorkoutPhase { idle, countdown, active, resting }

class CameraPreviewScreen extends StatefulWidget {
  final WorkoutConfig config;
  final WorkoutSession? session;

  const CameraPreviewScreen({super.key, required this.config, this.session});

  @override
  State<CameraPreviewScreen> createState() => _CameraPreviewScreenState();
}

class _CameraPreviewScreenState extends State<CameraPreviewScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  CameraController? _controller;
  bool _initialized = false;
  bool _isDetecting = false;
  bool _soundEnabled = true;

  final _poseDetector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
  );

  late final ExerciseTrackingConfig _cfg;
  late final bool _trackingAvailable;
  late final RepCounter _leftCounter;
  late final RepCounter _rightCounter;
  double? _smoothedLeftAngle;
  double? _smoothedRightAngle;

  bool get _isDual => _cfg.mode == TrackingMode.dualIndependent;

  Pose? _detectedPose;

  final _stopwatch = Stopwatch();
  Timer? _uiTimer;
  Timer? _countdownTimer;
  Timer? _restTimer;

  _WorkoutPhase _phase = _WorkoutPhase.idle;
  int _countdownValue = 3;
  int _restSecondsLeft = 120;

  int _currentSetIndex = 0;
  final List<SetResult> _completedSets = [];
  bool _targetReachedThisSet = false;
  bool _showMotivationPopup = false;
  bool _paused = false;

  /// Ohne Kamera (keine Berechtigung oder in den Einstellungen aus):
  /// kein Kamerabild, Reps werden per +/- selbst gezählt.
  bool _manual = false;
  int _manualLeft = 0;
  int _manualRight = 0;

  /// Selbst zählen: ohne Kamera oder bei Übungen ohne Tracking (z.B. Burpees).
  bool get _countManually =>
      !_isTimed && (_manual || !_trackingAvailable);
  DateTime? _workoutStartTime;

  bool get _isLastSet => _currentSetIndex + 1 >= widget.config.sets;

  @override
  void initState() {
    super.initState();
    _trackingAvailable = hasTracking(widget.config.exercise);
    _cfg = trackingConfigs[widget.config.exercise] ?? trackingConfigs[Exercise.squats]!;
    _leftCounter = RepCounter(
      extendedThreshold: _cfg.extendedThreshold,
      contractedThreshold: _cfg.contractedThreshold,
      stabilityFrames: _cfg.stabilityFrames,
      startContracted: _cfg.startContracted,
    );
    _rightCounter = RepCounter(
      extendedThreshold: _cfg.extendedThreshold,
      contractedThreshold: _cfg.contractedThreshold,
      stabilityFrames: _cfg.stabilityFrames,
      startContracted: _cfg.startContracted,
    );
    UserPrefsService.getSoundEnabled().then((v) {
  if (mounted) setState(() => _soundEnabled = v);
});
    _setup();
  }

  Future<void> _setup() async {
    final canTrack = await CameraAccess.canTrack();
    if (!mounted) return;
    if (!canTrack) {
      setState(() {
        _manual = true;
        _initialized = true;
      });
      return;
    }
    try {
      await _initCamera();
    } catch (e) {
      // Kamera nicht verfügbar → trotzdem trainieren, eben ohne Tracking
      debugPrint('Kamera-Start fehlgeschlagen: $e');
      if (mounted) {
        setState(() {
          _manual = true;
          _initialized = true;
        });
      }
      return;
    }
    if (mounted) await _showCameraHintOnce();
  }

  int get _manualReps => _isDual ? _manualLeft.clamp(0, _manualRight) : _manualLeft;

  /// Ohne Kamera: Wiederholungen nach dem Satz eintragen.
  Future<void> _enterManualReps() async {
    if (_phase != _WorkoutPhase.active) return;
    final target = widget.config.targetReps;
    final result = await showModalBottomSheet<({int left, int right})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _C.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _RepEntrySheet(
        isDual: _isDual,
        left: _manualLeft > 0 ? _manualLeft : target,
        right: _manualRight > 0 ? _manualRight : target,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _manualLeft = result.left;
      _manualRight = _isDual ? result.right : 0;
      if (!_targetReachedThisSet && _manualReps >= target) {
        _targetReachedThisSet = true;
        if (_isLastSet) _showMotivationPopup = true;
      }
    });
  }

  /// Satz abschließen. Ohne Kamera und ohne eingetragene Reps
  /// erst den Eintrage-Dialog öffnen.
  Future<void> _onFinishPressed() async {
    if (_countManually && _manualLeft == 0 && _manualRight == 0) {
      await _enterManualReps();
      return;
    }
    _finishCurrentSet();
  }

  /// Einmaliger Hinweis vor der allerersten Übung.
  Future<void> _showCameraHintOnce() async {
    if (await UserPrefsService.getFlag('camera_hint_seen')) return;
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.surface,
        title: Row(
          children: [
            Icon(Icons.videocam_outlined, color: _C.cyan),
            SizedBox(width: 10),
            Text(t('Kurz vorab', 'Quick note'), style: TextStyle(color: _C.text)),
          ],
        ),
        content: Text(
          t('• Die Kamera erkennt deine Bewegungen nur auf deinem Handy – es wird nichts aufgenommen oder hochgeladen.\n\n'
          '• Stell das Handy stabil auf, sodass dein ganzer Körper im Bild ist.\n\n'
          '• Über das ? oben rechts siehst du, ob von vorne oder von der Seite gefilmt wird.\n\n'
          '• Falsch gezählt? Du kannst die Reps danach korrigieren.', '• The camera recognizes your movements only on your phone – nothing is recorded or uploaded.\n\n' '• Place your phone steadily so your whole body is in the frame.\n\n' '• The ? at the top right shows whether to film from the front or the side.\n\n' '• Miscounted? You can correct the reps afterwards.'),
          style: TextStyle(color: _C.t70, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Verstanden', 'Got it')),
          ),
        ],
      ),
    );
    await UserPrefsService.setFlag('camera_hint_seen');
  }

  void _togglePause() {
    if (_phase != _WorkoutPhase.active) return;
    setState(() {
      _paused = !_paused;
      if (_paused) {
        _stopwatch.stop();
      } else {
        // Glättung neu starten, damit die Pause keine Wiederholung auslöst
        _smoothedLeftAngle = null;
        _smoothedRightAngle = null;
        _stopwatch.start();
      }
    });
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      frontCamera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );

    await _controller!.initialize();
    if (!mounted) return;
    setState(() => _initialized = true);

    _controller!.startImageStream(_processCameraImage);
  }

  void _startCountdown() {
    setState(() {
      _phase = _WorkoutPhase.countdown;
      _countdownValue = 3;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdownValue <= 1) {
        timer.cancel();
        _beginSet();
      } else {
        setState(() => _countdownValue--);
      }
    });
  }

  void _beginSet() {
    _workoutStartTime ??= DateTime.now();
    _leftCounter.reset();
    _rightCounter.reset();
    _smoothedLeftAngle = null;
    _smoothedRightAngle = null;
    _targetReachedThisSet = false;
    _showMotivationPopup = false;
    _manualLeft = 0;
    _manualRight = 0;
    _stopwatch
      ..reset()
      ..start();
    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      _checkTimedTarget();
    });
    setState(() => _phase = _WorkoutPhase.active);
  }

  bool get _isTimed => widget.config.exercise.isTimed;

  /// Zeitübung: Zielzeit erreicht → Ton, dann wie bei erreichten Reps.
  void _checkTimedTarget() {
    if (!_isTimed || _paused || _phase != _WorkoutPhase.active) return;
    if (_targetReachedThisSet) return;
    if (_stopwatch.elapsed.inSeconds < widget.config.targetReps) return;
    _targetReachedThisSet = true;
    _playRepSound();
    if (_isLastSet) {
      setState(() => _showMotivationPopup = true);
    } else {
      _finishCurrentSet();
    }
  }

  void _finishCurrentSet() {
    _paused = false;
    _stopwatch.stop();
    _uiTimer?.cancel();

    // Zeitübung: gehaltene Sekunden landen in leftReps
    final int leftReps;
    final int rightReps;
    if (_isTimed) {
      leftReps = _stopwatch.elapsed.inSeconds;
      rightReps = 0;
    } else if (_countManually) {
      leftReps = _manualLeft;
      rightReps = _isDual ? _manualRight : 0;
    } else {
      leftReps = _leftCounter.reps;
      rightReps = _isDual ? _rightCounter.reps : 0;
    }

    _completedSets.add(SetResult(
      leftReps: leftReps,
      rightReps: rightReps,
      duration: _stopwatch.elapsed,
    ));

    if (_isLastSet) {
      _goToSummary();
      return;
    }

    _currentSetIndex++;
    setState(() {
      _phase = _WorkoutPhase.resting;
      _restSecondsLeft = widget.config.restSeconds;
    });
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_restSecondsLeft <= 1) {
        timer.cancel();
        _startCountdown();
      } else {
        setState(() => _restSecondsLeft--);
      }
    });
  }

  void _skipRest() {
    _restTimer?.cancel();
    _startCountdown();
  }

  void _abortWorkout() {
    _stopwatch.stop();
    _uiTimer?.cancel();
    _countdownTimer?.cancel();
    _restTimer?.cancel();

    if (widget.session != null) {
      // Abgeschlossene Sätze dieser Übung behalten, dann zur Plan-Übersicht
      final session = widget.session!;
      if (_completedSets.isNotEmpty) {
        session.results[widget.config.exercise] = List.of(_completedSets);
      }
      if (session.results.isEmpty) {
        Navigator.of(context).pop();
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PlanSummaryScreen.live(session: session),
        ),
      );
    } else {
      final totalElapsed = _workoutStartTime != null
          ? DateTime.now().difference(_workoutStartTime!)
          : Duration.zero;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => WorkoutSummaryScreen(
            config: widget.config,
            completedSets: _completedSets,
            totalElapsed: totalElapsed,
            session: null,
          ),
        ),
      );
    }
  }

  Future<void> _confirmAbort() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.surface,
        title: Text(t('Training beenden?', 'End workout?'),
            style: TextStyle(color: _C.text)),
        content: Text(
          t('Willst du das Training beenden? Bereits abgeschlossene Sätze werden gespeichert und du kommst zur Übersicht.', 'Do you want to end the workout? Completed sets are saved and you will see the summary.'),
          style: TextStyle(color: _C.t70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('Abbrechen', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('Beenden', 'End'),
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true) _abortWorkout();
  }

  void _goToSummary() {
  if (widget.session != null) {
    widget.session!.results[widget.config.exercise] = List.of(_completedSets);
  }

  final totalElapsed = _workoutStartTime != null
      ? DateTime.now().difference(_workoutStartTime!)
      : Duration.zero;

  Navigator.of(context).pushReplacement(
    MaterialPageRoute(
      builder: (_) => WorkoutSummaryScreen(
        config: widget.config,
        completedSets: _completedSets,
        totalElapsed: totalElapsed,
        session: widget.session,
      ),
    ),
  );
}

  double? _confidentAngle(
    Pose pose,
    PoseLandmarkType a,
    PoseLandmarkType b,
    PoseLandmarkType c,
  ) {
    final pa = pose.landmarks[a];
    final pb = pose.landmarks[b];
    final pc = pose.landmarks[c];
    if (pa == null || pb == null || pc == null) return null;

    final avgConfidence = (pa.likelihood + pb.likelihood + pc.likelihood) / 3;
    if (avgConfidence < _cfg.minConfidence) return null;

    return calculateAngle(pa, pb, pc);
  }

  Future<void> _toggleSound() async {
    final v = !_soundEnabled;
    setState(() => _soundEnabled = v);
    await UserPrefsService.setSoundEnabled(v);
  }

  void _playRepSound() async {
  if (!_soundEnabled) return;
  await _audioPlayer.play(AssetSource('sounds/rep_beep.mp3'));
  HapticFeedback.mediumImpact();
}

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isDetecting) return;
    _isDetecting = true;

    try {
      final inputImage = _buildInputImage(image);
      if (inputImage != null) {
        final poses = await _poseDetector.processImage(inputImage);
        if (mounted && poses.isNotEmpty) {
          final pose = poses.first;

          if (_phase == _WorkoutPhase.active &&
              !_paused &&
              _trackingAvailable) {
            final rawLeft =
                _confidentAngle(pose, _cfg.leftA, _cfg.leftB, _cfg.leftC);
            final rawRight =
                _confidentAngle(pose, _cfg.rightA, _cfg.rightB, _cfg.rightC);

            if (_isDual) {
              if (rawLeft != null) {
                _smoothedLeftAngle = _smoothedLeftAngle == null
                    ? rawLeft
                    : (_smoothedLeftAngle! * 0.7 + rawLeft * 0.3);
                if (_leftCounter.update(_smoothedLeftAngle!)) _playRepSound();
              }
              if (rawRight != null) {
                _smoothedRightAngle = _smoothedRightAngle == null
                    ? rawRight
                    : (_smoothedRightAngle! * 0.7 + rawRight * 0.3);
                if (_rightCounter.update(_smoothedRightAngle!)) {
                  _playRepSound();
                }
              }

              if (!_targetReachedThisSet &&
                  _leftCounter.reps >= widget.config.targetReps &&
                  _rightCounter.reps >= widget.config.targetReps) {
                _targetReachedThisSet = true;
                if (_isLastSet) {
                  setState(() => _showMotivationPopup = true);
                } else {
                  _finishCurrentSet();
                }
              }
            } else {
              double? avg;
              if (rawLeft != null && rawRight != null) {
                avg = (rawLeft + rawRight) / 2;
              } else if (rawLeft != null) {
                avg = rawLeft;
              } else if (rawRight != null) {
                avg = rawRight;
              }

              if (avg != null) {
                _smoothedLeftAngle = _smoothedLeftAngle == null
                    ? avg
                    : (_smoothedLeftAngle! * 0.7 + avg * 0.3);
                if (_leftCounter.update(_smoothedLeftAngle!)) {
                  _playRepSound();
                }
              }

              if (!_targetReachedThisSet &&
                  _leftCounter.reps >= widget.config.targetReps) {
                _targetReachedThisSet = true;
                if (_isLastSet) {
                  setState(() => _showMotivationPopup = true);
                } else {
                  _finishCurrentSet();
                }
              }
            }
          }

          setState(() => _detectedPose = pose);
        }
      }
    } catch (e) {
      debugPrint('Pose detection error: $e');
    } finally {
      _isDetecting = false;
    }
  }

  InputImage? _buildInputImage(CameraImage image) {
    final camera = _controller!.description;
    final rotation =
        InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    return InputImage.fromBytes(
      bytes: image.planes.first.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  @override
  void dispose() {
    _uiTimer?.cancel();
    _countdownTimer?.cancel();
    _restTimer?.cancel();
    _controller?.dispose();
    _poseDetector.close();
    _audioPlayer.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    _C.light = _manual && !ThemeController.isDark.value;
    Widget scaffold;

    if (!_initialized || (!_manual && _controller == null)) {
      scaffold = const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    } else {
      final bottomSafe = MediaQuery.of(context).padding.bottom;

      scaffold = Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_manual)
              const _ManualBackground()
            else
              CameraPreview(_controller!),
            if (!_manual && _detectedPose != null && _phase != _WorkoutPhase.resting)
              CustomPaint(
                painter: PosePainter(
                  pose: _detectedPose!,
                  imageSize: Size(
                    _controller!.value.previewSize!.height,
                    _controller!.value.previewSize!.width,
                  ),
                ),
              ),

            // Nur bei idle ein Icon (Pfeil zurück), sonst gar keins
            if (_phase == _WorkoutPhase.idle)
              Positioned(
                top: 48,
                left: 20,
                child: _CircleIconButton(
                  icon: Icons.arrow_back,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),

            if (_phase == _WorkoutPhase.active ||
                _phase == _WorkoutPhase.resting) ...[
              Positioned(
                top: 48,
                left: 20,
                child: _CircleIconButton(
                  icon: _soundEnabled ? Icons.volume_up : Icons.volume_off,
                  onTap: _toggleSound,
                ),
              ),
            ],

            if (_phase != _WorkoutPhase.countdown)
              Positioned(
                top: 48,
                right: 20,
                child: _CircleIconButton(
                  icon: Icons.help_outline,
                  onTap: () =>
                      showExerciseInfoDialog(context, widget.config.exercise),
                ),
              ),

            if (_phase == _WorkoutPhase.active) ...[
              Positioned(
                top: 48,
                left: 76,
                right: 76,
                child: Column(
                  children: [
                    _SetBadge(
                      current: _currentSetIndex + 1,
                      total: widget.config.sets,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t('Ziel: ${formatAmount(widget.config.exercise, widget.config.targetReps)}', 'Target: ${formatAmount(widget.config.exercise, widget.config.targetReps)}'),
                      style: TextStyle(
                        color: _C.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        shadows: [Shadow(color: _C.shadow, blurRadius: 6)],
                      ),
                    ),
                  ],
                ),
              ),
              if (_isTimed)
                Positioned(
                  top: 130,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _HoldTimer(
                      elapsed: _stopwatch.elapsed.inSeconds,
                      target: widget.config.targetReps,
                    ),
                  ),
                )
              else if (_countManually)
                Positioned(
                  top: 120,
                  left: 20,
                  right: 20,
                  child: Column(
                   children: [
                  _ManualCounter(
                    left: _manualLeft,
                    right: _manualRight,
                    isDual: _isDual,
                    hint: _manual
                        ? t('Ohne Kamera: Trainiere ganz normal und trag danach deine Wiederholungen ein.',
                            'Without camera: just train and enter your reps afterwards.')
                        : t('Für diese Übung gibt es noch kein automatisches Zählen. Trag deine Wiederholungen nach dem Satz ein.',
                            'No automatic counting for this exercise yet. Enter your reps after the set.'),
                    onEnter: _enterManualReps,
                  ),
                  const SizedBox(height: 16),
                  _SetOverview(
                    total: widget.config.sets,
                    current: _currentSetIndex,
                    done: _completedSets,
                    isDual: _isDual,
                    target: widget.config.targetReps,
                  ),
                   ],
                  ),
                )
              else if (_isDual) ...[
                Positioned(
                  top: 130,
                  left: 20,
                  child: RepCounterOverlay(
                    reps: _leftCounter.reps,
                    stage: _leftCounter.stage,
                    label: t('LINKS', 'LEFT'),
                  ),
                ),
                Positioned(
                  top: 130,
                  right: 20,
                  child: RepCounterOverlay(
                    reps: _rightCounter.reps,
                    stage: _rightCounter.stage,
                    label: t('RECHTS', 'RIGHT'),
                  ),
                ),
              ] else
                Positioned(
                  top: 130,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: RepCounterOverlay(
                      reps: _leftCounter.reps,
                      stage: _leftCounter.stage,
                      label: 'REPS',
                    ),
                  ),
                ),
              WorkoutStatsBar(
                elapsed: _stopwatch.elapsed,
                bottomOffset: 110 + bottomSafe,
              ),
            ],

            if (_phase == _WorkoutPhase.countdown)
              Container(
                color: _C.scrim54,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Text(
                      '$_countdownValue',
                      key: ValueKey(_countdownValue),
                      style: TextStyle(
                        fontSize: 120,
                        fontWeight: FontWeight.w900,
                        color: _C.cyan,
                      ),
                    ),
                  ),
                ),
              ),

            if (_phase == _WorkoutPhase.resting)
              Container(
                color: _C.bg,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        t('PAUSE', 'REST'),
                        style: TextStyle(
                          color: _C.t54,
                          letterSpacing: 4,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _formatDuration(Duration(seconds: _restSecondsLeft)),
                        style: TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.w900,
                          color: _C.cyan,
                        ),
                      ),
                      const SizedBox(height: 32),
                      OutlinedButton(
                        onPressed: _skipRest,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _C.text,
                          side: BorderSide(color: _C.t24),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: Text(t('Überspringen', 'Skip')),
                      ),
                    ],
                  ),
                ),
              ),

            if (_phase == _WorkoutPhase.active && _paused)
              GestureDetector(
                onTap: _togglePause,
                child: Container(
                  color: _C.scrim75,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.pause_circle_outline,
                            color: _C.cyan, size: 72),
                        SizedBox(height: 12),
                        Text(t('PAUSIERT', 'PAUSED'),
                            style: TextStyle(
                                color: _C.text,
                                fontSize: 28,
                                letterSpacing: 4,
                                fontWeight: FontWeight.w900)),
                        SizedBox(height: 8),
                        Text(t('Tippen zum Fortsetzen', 'Tap to resume'),
                            style: TextStyle(color: _C.t60)),
                      ],
                    ),
                  ),
                ),
              ),

            if (_showMotivationPopup)
              Positioned(
                top: 0,
                bottom: 0,
                left: 20,
                right: 20,
                child: Center(child: _MotivationBanner(isTimed: _isTimed)),
              ),

            if (_phase == _WorkoutPhase.idle ||
                _phase == _WorkoutPhase.active)
              Positioned(
                bottom: 24 + bottomSafe,
                left: 24,
                right: 24,
                child: _phase == _WorkoutPhase.idle
                    ? _ActionButton(
                        label: 'Start',
                        color: const Color(0xFF8E2DE2),
                        onTap: _startCountdown,
                      )
                    : Row(
                        children: [
                          SizedBox(
                            width: 58,
                            height: 58,
                            child: ElevatedButton(
                              onPressed: _togglePause,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _C.surface,
                                foregroundColor: _C.text,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(color: _C.t24),
                                ),
                                elevation: 6,
                              ),
                              child: Icon(
                                  _paused ? Icons.play_arrow : Icons.pause,
                                  size: 28),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ActionButton(
                              label: _isLastSet
                                  ? t('Zur Übersicht', 'To summary')
                                  : t('Satz fertig', 'Set done'),
                              color: (_isLastSet && _targetReachedThisSet)
                                  ? Colors.green
                                  : Colors.orange,
                              onTap: _onFinishPressed,
                            ),
                          ),
                        ],
                      ),
              ),
          ],
        ),
      );
    }

    return PopScope(
      // Nur bei idle darf normal zurückgegangen werden,
      // bei aktivem Training immer erst Bestätigung
      canPop: _phase == _WorkoutPhase.idle,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _confirmAbort();
      },
      child: scaffold,
    );
  }
}

class _SetBadge extends StatelessWidget {
  final int current;
  final int total;

  const _SetBadge({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _C.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _C.t12),
      ),
      child: Text(
        t('SATZ $current / $total', 'SET $current / $total'),
        style: TextStyle(
          color: _C.text,
          fontWeight: FontWeight.bold,
          fontSize: 12,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _MotivationBanner extends StatelessWidget {
  final bool isTimed;
  const _MotivationBanner({this.isTimed = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.shade700,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.redAccent, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withValues(alpha: 0.5),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.local_fire_department, color: _C.text, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              isTimed
                  ? t('ZIEL GESCHAFFT!\nHalte so lange du noch kannst!', 'TARGET REACHED!\nHold as long as you can!')
                  : t('ÜBUNG GESCHAFFT!\nZieh jetzt bis zum Muskelversagen durch!', 'EXERCISE DONE!\nNow push on to muscle failure!'),
              style: TextStyle(
                color: _C.text,
                fontWeight: FontWeight.w900,
                fontSize: 19,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 6,
        ),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _C.scrim45,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: _C.text),
        ),
      ),
    );
  }
}

/// Großer Timer für Zeitübungen (Plank) mit Fortschrittsring.
class _HoldTimer extends StatelessWidget {
  final int elapsed;
  final int target;
  const _HoldTimer({required this.elapsed, required this.target});

  @override
  Widget build(BuildContext context) {
    final done = elapsed >= target;
    final accent = done ? _C.green : _C.cyan;
    final progress = target <= 0 ? 1.0 : (elapsed / target).clamp(0.0, 1.0);
    return Container(
      width: 170,
      height: 170,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _C.surface.withValues(alpha: 0.85),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 16),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 150,
            height: 150,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 8,
              color: accent,
              backgroundColor: _C.t12,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatSeconds(elapsed).replaceAll(' min', '').replaceAll(' s', ''),
                style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: _C.text),
              ),
              Text(
                done ? t('ZIEL ERREICHT', 'TARGET REACHED') : t('HALTEN', 'HOLD'),
                style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 2,
                    color: accent,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


/// Hintergrund im manuellen Modus (statt Kamerabild).
class _ManualBackground extends StatelessWidget {
  const _ManualBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_C.bgTop, _C.bg],
        ),
      ),
    );
  }
}

/// Ohne Kamera: Übersicht über die Sätze dieser Übung.
class _SetOverview extends StatelessWidget {
  final int total;
  final int current;
  final List<SetResult> done;
  final bool isDual;
  final int target;

  const _SetOverview({
    required this.total,
    required this.current,
    required this.done,
    required this.isDual,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: _C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.t12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('SÄTZE', 'SETS'),
              style: TextStyle(
                  color: _C.t54,
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          for (var i = 0; i < total; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(
                    i < done.length
                        ? Icons.check_circle
                        : i == current
                            ? Icons.play_circle_outline
                            : Icons.radio_button_unchecked,
                    size: 20,
                    color: i < done.length
                        ? _C.green
                        : i == current
                            ? _C.cyan
                            : _C.t24,
                  ),
                  const SizedBox(width: 10),
                  Text(t('Satz ${i + 1}', 'Set ${i + 1}'),
                      style: TextStyle(
                          color: i <= current ? _C.text : _C.t38,
                          fontWeight: i == current ? FontWeight.bold : FontWeight.normal)),
                  const Spacer(),
                  Text(
                    i < done.length
                        ? (isDual
                            ? 'L ${done[i].leftReps} · R ${done[i].rightReps}'
                            : t('${done[i].leftReps} Wdh.', '${done[i].leftReps} reps'))
                        : i == current
                            ? t('läuft', 'now')
                            : t('Ziel $target', 'Target $target'),
                    style: TextStyle(
                        color: i < done.length ? _C.text : _C.t38, fontSize: 13),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Ohne Kamera: zeigt die eingetragenen Reps und den Eintragen-Button.
class _ManualCounter extends StatelessWidget {
  final int left;
  final int right;
  final bool isDual;
  final String hint;
  final VoidCallback onEnter;

  const _ManualCounter({
    required this.left,
    required this.right,
    required this.isDual,
    required this.hint,
    required this.onEnter,
  });

  Widget _value(String label, int v) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(v > 0 ? '$v' : '–',
              style: TextStyle(
                  color: _C.text, fontSize: 56, fontWeight: FontWeight.bold)),
          Text(label,
              style: TextStyle(
                  color: _C.t54,
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w600)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final entered = left > 0 || right > 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          decoration: BoxDecoration(
            color: _C.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _C.t12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isDual)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _value(t('LINKS', 'LEFT'), left),
                    _value(t('RECHTS', 'RIGHT'), right),
                  ],
                )
              else
                _value('REPS', left),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: onEnter,
                  icon: Icon(entered ? Icons.edit_outlined : Icons.edit_note, size: 22),
                  label: Text(
                    entered
                        ? t('Wiederholungen ändern', 'Edit reps')
                        : t('Wiederholungen eintragen', 'Enter reps'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8E2DE2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          hint,
          textAlign: TextAlign.center,
          style: TextStyle(color: _C.t54, fontSize: 12.5),
        ),
      ],
    );
  }
}

/// Bottom-Sheet zum Eintragen der Reps (bei Zwei-Seiten-Übungen pro Seite).
class _RepEntrySheet extends StatefulWidget {
  final bool isDual;
  final int left;
  final int right;

  const _RepEntrySheet({
    required this.isDual,
    required this.left,
    required this.right,
  });

  @override
  State<_RepEntrySheet> createState() => _RepEntrySheetState();
}

class _RepEntrySheetState extends State<_RepEntrySheet> {
  late final _leftCtrl = TextEditingController(text: '${widget.left}');
  late final _rightCtrl = TextEditingController(text: '${widget.right}');

  @override
  void dispose() {
    _leftCtrl.dispose();
    _rightCtrl.dispose();
    super.dispose();
  }

  int _read(TextEditingController c) =>
      (int.tryParse(c.text.trim()) ?? 0).clamp(0, 999);

  void _step(TextEditingController c, int delta) {
    final v = (_read(c) + delta).clamp(0, 999);
    setState(() => c.text = '$v');
  }

  Widget _row(String label, TextEditingController c) => Column(
        children: [
          Text(label,
              style: TextStyle(
                  color: _C.t54,
                  fontSize: 12,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundButton(icon: Icons.remove, onTap: () => _step(c, -1), size: 52),
              const SizedBox(width: 16),
              SizedBox(
                width: 100,
                child: TextField(
                  controller: c,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: _C.text, fontSize: 44, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(border: InputBorder.none),
                ),
              ),
              const SizedBox(width: 16),
              _RoundButton(
                  icon: Icons.add,
                  onTap: () => _step(c, 1),
                  size: 52,
                  color: const Color(0xFF8E2DE2)),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t('Wiederholungen eintragen', 'Enter reps'),
                style: TextStyle(
                    color: _C.text, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            if (widget.isDual) ...[
              _row(t('LINKS', 'LEFT'), _leftCtrl),
              const SizedBox(height: 16),
              _row(t('RECHTS', 'RIGHT'), _rightCtrl),
            ] else
              _row('REPS', _leftCtrl),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(
                    context, (left: _read(_leftCtrl), right: _read(_rightCtrl))),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8E2DE2),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(t('Speichern', 'Save'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color color;

  const _RoundButton({
    required this.icon,
    required this.onTap,
    required this.size,
    this.color = const Color(0xFF2A2A35),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: _C.text, size: size * 0.45),
        ),
      ),
    );
  }
}


/// Farben des Trainings-Bildschirms. Mit Kamera immer dunkel (Overlay auf dem
/// Kamerabild), ohne Kamera passend zum gewählten Design.
class _C {
  static bool light = false;

  static Color get bg => light ? AppColors.bg : const Color(0xFF0D0D12);
  static Color get bgTop => light ? const Color(0xFFE9E4F5) : const Color(0xFF1A1030);
  static Color get surface => light ? AppColors.surface : const Color(0xFF17171F);
  static Color get text => light ? AppColors.text : Colors.white;
  static Color get t70 => light ? AppColors.t70 : Colors.white70;
  static Color get t60 => light ? AppColors.t60 : Colors.white60;
  static Color get t54 => light ? AppColors.t54 : Colors.white54;
  static Color get t38 => light ? AppColors.t38 : Colors.white38;
  static Color get t24 => light ? AppColors.t24 : Colors.white24;
  static Color get t12 => light ? AppColors.t12 : Colors.white12;
  static Color get t10 => light ? AppColors.t10 : Colors.white10;
  static Color get cyan => light ? AppColors.cyan : Colors.cyanAccent;
  static Color get green => light ? AppColors.green : Colors.greenAccent;
  static Color get scrim45 => light ? Colors.white.withValues(alpha: 0.7) : Colors.black45;
  static Color get scrim54 => light ? Colors.white.withValues(alpha: 0.75) : Colors.black54;
  static Color get scrim75 => light ? Colors.white.withValues(alpha: 0.85) : Colors.black.withValues(alpha: 0.75);
  static Color get shadow => light ? Colors.transparent : Colors.black;
}
