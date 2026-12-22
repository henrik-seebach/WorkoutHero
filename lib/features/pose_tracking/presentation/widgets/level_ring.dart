import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Animierter Avatar-Rahmen. Alle 5 Level ein neuer, aufwendigerer Stil:
///  1–4  Basis      – rotierender Lila/Cyan-Verlauf, ohne Leuchten
///  5–9  Pulsar     – dicker Verlauf + pulsierender Halo
/// 10–14 Orbit      – Doppelring + kreisende Lichtpunkte
/// 15–19 Inferno    – flackernde Flammenzungen
/// 20–24 Goldkrone  – Gold-Verlauf + funkelnde Sterne
/// 25+   Prisma     – Regenbogen, Doppelring, Sterne, Pulsieren
class LevelRing extends StatefulWidget {
  final int level;
  final Widget child;
  final double size;
  const LevelRing({
    super.key,
    required this.level,
    required this.child,
    this.size = 112,
  });

  @override
  State<LevelRing> createState() => _LevelRingState();
}

class _LevelRingState extends State<LevelRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => CustomPaint(
          painter: _RingPainter(tier: (widget.level ~/ 5).clamp(0, 5), t: _c.value),
          child: child,
        ),
        child: Center(child: widget.child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final int tier;
  final double t; // 0..1, läuft endlos
  _RingPainter({required this.tier, required this.t});

  static const _purple = Color(0xFF8E2DE2);
  static Color get _cyan => AppColors.cyan;

  double get _rot => t * 2 * pi;
  double _pulse(double speed) => 0.5 + 0.5 * sin(t * 2 * pi * speed);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 14; // Platz für Glow/Deko außen

    switch (tier) {
      case 0:
        _gradientRing(canvas, c, r, 3, [_purple, _cyan, _purple]);
      case 1:
        _halo(canvas, c, r, _purple, 10 + 8 * _pulse(2));
        _gradientRing(canvas, c, r, 5, [_purple, _cyan, Color(0xFFB57BFF), _purple], glow: 8);
      case 2:
        _gradientRing(canvas, c, r + 7, 1.5,
            [_cyan.withValues(alpha: 0.2), _cyan, _cyan.withValues(alpha: 0.2)],
            reverse: true);
        _gradientRing(canvas, c, r, 4, [_cyan, _purple, _cyan], glow: 8);
        _orbitDots(canvas, c, r + 7, 3, _cyan);
      case 3:
        _flames(canvas, c, r);
        _gradientRing(canvas, c, r, 4,
            const [Color(0xFFFF3D00), Color(0xFFFFC400), Color(0xFFFF6D00), Color(0xFFFF3D00)],
            glow: 10);
      case 4:
        _halo(canvas, c, r, Colors.amber, 12 + 8 * _pulse(1.5));
        _gradientRing(canvas, c, r, 6,
            const [Color(0xFFFFD700), Color(0xFFFFF8E1), Color(0xFFB8860B), Color(0xFFFFD700)],
            glow: 10);
        _stars(canvas, c, r + 10, 6, const Color(0xFFFFE57F));
      default:
        final rainbow = [
          for (var i = 0; i <= 6; i++)
            HSVColor.fromAHSV(1, (i * 60 + t * 360) % 360, 0.75, 1).toColor()
        ];
        _halo(canvas, c, r, HSVColor.fromAHSV(1, t * 360, 0.7, 1).toColor(),
            14 + 10 * _pulse(2));
        _gradientRing(canvas, c, r + 7, 2, rainbow, reverse: true);
        _gradientRing(canvas, c, r, 6, rainbow, glow: 12);
        _stars(canvas, c, r + 12, 8, Colors.white);
    }
  }

  void _gradientRing(Canvas canvas, Offset c, double r, double width,
      List<Color> colors,
      {double glow = 0, bool reverse = false}) {
    final rect = Rect.fromCircle(center: c, radius: r);
    final shader = SweepGradient(
      colors: colors,
      transform: GradientRotation(reverse ? -_rot : _rot),
    ).createShader(rect);

    if (glow > 0) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 2
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow),
      );
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  void _halo(Canvas canvas, Offset c, double r, Color color, double blur) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );
  }

  void _orbitDots(Canvas canvas, Offset c, double r, int count, Color color) {
    for (var i = 0; i < count; i++) {
      final a = _rot * 2 + i * 2 * pi / count;
      final p = c + Offset(cos(a), sin(a)) * r;
      canvas.drawCircle(p, 6,
          Paint()
            ..color = color.withValues(alpha: 0.5)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawCircle(p, 3, Paint()..color = AppColors.text);
    }
  }

  void _flames(Canvas canvas, Offset c, double r) {
    const count = 18;
    for (var i = 0; i < count; i++) {
      final a = i * 2 * pi / count + _rot * 0.3;
      final flicker = 0.5 + 0.5 * sin(t * 2 * pi * 4 + i * 1.7);
      final len = 6 + 8 * flicker;
      final dir = Offset(cos(a), sin(a));
      final side = Offset(-dir.dy, dir.dx);
      final base = c + dir * r;
      final tip = c + dir * (r + len);
      final path = Path()
        ..moveTo((base + side * 4).dx, (base + side * 4).dy)
        ..quadraticBezierTo((base + dir * len * 0.6 + side * 3).dx,
            (base + dir * len * 0.6 + side * 3).dy, tip.dx, tip.dy)
        ..quadraticBezierTo((base + dir * len * 0.6 - side * 3).dx,
            (base + dir * len * 0.6 - side * 3).dy,
            (base - side * 4).dx, (base - side * 4).dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = Color.lerp(const Color(0xFFFF3D00), const Color(0xFFFFD54F), flicker)!
              .withValues(alpha: 0.9)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }
  }

  void _stars(Canvas canvas, Offset c, double r, int count, Color color) {
    for (var i = 0; i < count; i++) {
      final a = i * 2 * pi / count - _rot * 0.5;
      final twinkle = 0.5 + 0.5 * sin(t * 2 * pi * 3 + i * 2.1);
      final p = c + Offset(cos(a), sin(a)) * r;
      final s = 2.5 + 3.5 * twinkle;
      final star = Path()
        ..moveTo(p.dx, p.dy - s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx + s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx - s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - s)
        ..close();
      canvas.drawPath(
          star, Paint()..color = color.withValues(alpha: 0.4 + 0.6 * twinkle));
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.t != t || old.tier != tier;
}
