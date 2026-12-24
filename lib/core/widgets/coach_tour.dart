import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n.dart';

/// Keys für Elemente, auf die die Einführung zeigt.
class TourKeys {
  static final navBar = GlobalKey(debugLabel: 'tour_navBar');
  static final createPlan = GlobalKey(debugLabel: 'tour_createPlan');
  static final firstQuest = GlobalKey(debugLabel: 'tour_firstQuest');

  /// Erhöhen, um die Einführung erneut zu starten (z. B. aus den Einstellungen).
  static final replay = ValueNotifier<int>(0);
}

class CoachStep {
  /// Seite in der AppShell, die vorher angezeigt wird (null = bleibt).
  final int? page;

  /// Liefert das Rechteck des Ziels in globalen Koordinaten (null = mittig, ohne Ziel).
  final Rect? Function()? target;
  final String title;
  final String text;

  const CoachStep({
    this.page,
    this.target,
    required this.title,
    required this.text,
  });
}

/// Rechteck eines Widgets über seinen GlobalKey.
Rect? rectOfKey(GlobalKey key) {
  final ctx = key.currentContext;
  final box = ctx?.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Rechteck des i-ten Eintrags der BottomNavigationBar (count Einträge).
Rect? navItemRect(int index, int count) {
  final bar = rectOfKey(TourKeys.navBar);
  if (bar == null) return null;
  final w = bar.width / count;
  // Nur der obere Teil (ohne System-Navigationsleiste)
  return Rect.fromLTWH(bar.left + w * index, bar.top, w, math.min(bar.height, 64));
}

/// Dunkles Overlay mit Ausschnitt, Pfeil und Sprechblase.
class CoachTourOverlay extends StatefulWidget {
  final List<CoachStep> steps;
  final Future<void> Function(int page)? onPage;
  final VoidCallback onDone;

  const CoachTourOverlay({
    super.key,
    required this.steps,
    required this.onDone,
    this.onPage,
  });

  @override
  State<CoachTourOverlay> createState() => _CoachTourOverlayState();
}

class _CoachTourOverlayState extends State<CoachTourOverlay> {
  int _i = 0;
  Rect? _rect;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // Erst nach dem ersten Frame starten (nicht während des Builds die Seite wechseln)
    WidgetsBinding.instance.addPostFrameCallback((_) => _enter());
  }

  Future<void> _enter() async {
    if (!mounted) return;
    setState(() => _ready = false);
    final step = widget.steps[_i];
    Rect? r;
    try {
      if (step.page != null && widget.onPage != null) {
        await widget.onPage!(step.page!);
      }
      // Ziel kann erst nach dem Laden der Seite existieren -> kurz warten
      for (var tries = 0; tries < 15; tries++) {
        await Future.delayed(const Duration(milliseconds: 100));
        if (!mounted) return;
        r = step.target?.call();
        if (step.target == null || r != null) break;
      }
    } catch (e) {
      debugPrint('CoachTour: $e');
    }
    if (!mounted) return;
    // Ohne Ziel wird die Blase einfach mittig angezeigt
    setState(() {
      _rect = r?.inflate(6);
      _ready = true;
    });
  }

  void _next() {
    if (_i >= widget.steps.length - 1) {
      widget.onDone();
      return;
    }
    _i++;
    _enter();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final step = widget.steps[_i];
    final last = _i == widget.steps.length - 1;
    final rect = _rect;

    // Blase oberhalb, wenn das Ziel in der unteren Hälfte liegt
    final above = rect != null && rect.center.dy > size.height / 2;

    final bubble = Material(
      color: Colors.transparent,
      child: Container(
        width: math.min(size.width - 48, 360),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E2C),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF8E2DE2), width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(step.title,
                style: const TextStyle(
                    color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(step.text,
                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.35)),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('${_i + 1}/${widget.steps.length}',
                    style: const TextStyle(color: Colors.white38, fontSize: 12)),
                const Spacer(),
                if (!last)
                  TextButton(
                    onPressed: widget.onDone,
                    child: Text(t('Überspringen', 'Skip'),
                        style: const TextStyle(color: Colors.white54)),
                  ),
                const SizedBox(width: 4),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF8E2DE2)),
                  onPressed: _next,
                  child: Text(last ? t('Los geht\'s', 'Let\'s go') : t('Weiter', 'Next'),
                      style: const TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    const arrowLen = 46.0;
    Widget positionedBubble;
    if (rect == null) {
      positionedBubble = Center(child: bubble);
    } else if (above) {
      positionedBubble = Positioned(
        left: 0,
        right: 0,
        bottom: size.height - rect.top + arrowLen + 6,
        child: Center(child: bubble),
      );
    } else {
      positionedBubble = Positioned(
        left: 0,
        right: 0,
        top: rect.bottom + arrowLen + 6,
        child: Center(child: bubble),
      );
    }

    return Stack(
      children: [
        // Tippen auf den Hintergrund blockieren
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: CustomPaint(
              painter: _ShadePainter(hole: _ready ? rect : null, arrowAbove: above, arrowLen: arrowLen),
            ),
          ),
        ),
        if (_ready) positionedBubble,
      ],
    );
  }
}

class _ShadePainter extends CustomPainter {
  final Rect? hole;
  final bool arrowAbove;
  final double arrowLen;

  _ShadePainter({required this.hole, required this.arrowAbove, required this.arrowLen});

  @override
  void paint(Canvas canvas, Size size) {
    final shade = Paint()..color = Colors.black.withValues(alpha: 0.75);
    final full = Path()..addRect(Offset.zero & size);
    final h = hole;
    if (h == null) {
      canvas.drawPath(full, shade);
      return;
    }
    final cut = Path()..addRRect(RRect.fromRectAndRadius(h, const Radius.circular(14)));
    canvas.drawPath(Path.combine(PathOperation.difference, full, cut), shade);

    // Rahmen um das Ziel
    canvas.drawRRect(
      RRect.fromRectAndRadius(h, const Radius.circular(14)),
      Paint()
        ..color = const Color(0xFF8E2DE2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Pfeil von der Blase zum Ziel
    final x = h.center.dx;
    final tip = arrowAbove ? Offset(x, h.top - 4) : Offset(x, h.bottom + 4);
    final start = arrowAbove ? Offset(x, h.top - arrowLen) : Offset(x, h.bottom + arrowLen);
    final arrow = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(start, tip, arrow);
    final dir = arrowAbove ? -1.0 : 1.0;
    canvas.drawLine(tip, tip + Offset(-9, 11 * dir), arrow);
    canvas.drawLine(tip, tip + Offset(9, 11 * dir), arrow);
  }

  @override
  bool shouldRepaint(covariant _ShadePainter old) =>
      old.hole != hole || old.arrowAbove != arrowAbove;
}
