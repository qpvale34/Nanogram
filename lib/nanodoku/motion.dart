import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../settings/game_settings.dart';

bool quietMotion(BuildContext context) =>
    GameSettingsScope.of(context).reducedMotion ||
    MediaQuery.disableAnimationsOf(context);

enum Beat { rescue, miss, hint, arrival, reward, stamp }

/// Short, one-shot reactions. No idle tickers or extra hit-test surfaces.
class Reaction extends StatelessWidget {
  const Reaction(this.beat, {super.key, required this.child, this.seed = 0});
  final Widget child;
  final Beat beat;
  final int seed;

  @override
  Widget build(BuildContext context) {
    if (quietMotion(context)) return child;
    final sparkle = beat == Beat.rescue || beat == Beat.reward;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(
        milliseconds: switch (beat) {
          Beat.miss => 340,
          Beat.stamp => 170,
          Beat.hint => 630,
          Beat.reward => 1050,
          Beat.arrival => 610,
          Beat.rescue => 650,
        },
      ),
      child: child,
      builder: (_, t, content) {
        if (t >= 1 && beat != Beat.arrival) return content!;
        final jump = math.sin(math.pi * t);
        final scale = switch (beat) {
          Beat.miss => 1.0,
          Beat.hint => 1 + .17 * math.sin(3 * math.pi * t) * jump,
          Beat.arrival => .86 + .14 * Curves.easeOutBack.transform(t),
          _ =>
            .58 + .42 * Curves.easeOutBack.transform((t * 1.9).clamp(0.0, 1.0)),
        };
        final result = Transform.translate(
          transformHitTests: false,
          offset: Offset(
            beat == Beat.miss ? 6 * math.sin(t * math.pi * 6) * (1 - t) : 0,
            beat == Beat.arrival
                ? -10 * jump
                : beat == Beat.rescue
                ? -5 * jump
                : 0,
          ),
          child: Transform.rotate(
            angle: beat == Beat.rescue ? .12 * math.sin(t * 2 * math.pi) : 0,
            child: Transform.scale(scale: scale, child: content),
          ),
        );
        if (!sparkle) return result;
        return CustomPaint(foregroundPainter: _Sparks(t, seed), child: result);
      },
    );
  }
}

class _Sparks extends CustomPainter {
  _Sparks(this.t, this.seed);
  final double t;
  final int seed;
  static const colors = [
    Color(0xffffde80),
    Color(0xff8effdf),
    Color(0xffff93c1),
  ];
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.longestSide * .6, 58.0);
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    for (var i = 0; i < 10; i++) {
      final angle = math.pi * i / 5 + seed * .42;
      final delta = Offset.fromDirection(
        angle,
        radius * (.29 + .91 * Curves.easeOut.transform(t)),
      );
      final point = center + delta + Offset(0, t * t * 12);
      final length = math.sin(math.pi * t) * (i.isEven ? 3 : 2);
      paint.color = colors[i % 3].withValues(alpha: 1 - t * t);
      canvas.drawLine(
        point - Offset(0, length),
        point + Offset(0, length),
        paint,
      );
      canvas.drawLine(
        point - Offset(length, 0),
        point + Offset(length, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Sparks oldDelegate) =>
      t != oldDelegate.t || seed != oldDelegate.seed;
}
