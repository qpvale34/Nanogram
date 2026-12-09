import 'dart:math' as math;

import 'package:flutter/material.dart';

class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({super.key});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ConfettiParticle> _particles;

  static const List<Color> _palette = <Color>[
    Color(0xFFFDE047),
    Color(0xFF34D399),
    Color(0xFF60A5FA),
    Color(0xFFF472B6),
    Color(0xFFFB923C),
    Color(0xFFA78BFA),
  ];

  @override
  void initState() {
    super.initState();
    final math.Random rng = math.Random(42);
    _particles = List<_ConfettiParticle>.generate(42, (int index) {
      return _ConfettiParticle(
        x: rng.nextDouble(),
        yOffset: rng.nextDouble(),
        speed: 0.45 + rng.nextDouble() * 0.65,
        swayAmp: 0.02 + rng.nextDouble() * 0.04,
        swayFreq: 1.5 + rng.nextDouble() * 2.5,
        size: 5.0 + rng.nextDouble() * 5.0,
        rotationSpeed: (rng.nextDouble() - 0.5) * 8.0,
        color: _palette[index % _palette.length],
      );
    });

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return CustomPaint(
            painter: _ConfettiPainter(
              particles: _particles,
              progress: _controller.value,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _ConfettiParticle {
  const _ConfettiParticle({
    required this.x,
    required this.yOffset,
    required this.speed,
    required this.swayAmp,
    required this.swayFreq,
    required this.size,
    required this.rotationSpeed,
    required this.color,
  });

  final double x;
  final double yOffset;
  final double speed;
  final double swayAmp;
  final double swayFreq;
  final double size;
  final double rotationSpeed;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.particles, required this.progress});

  final List<_ConfettiParticle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || progress == 1.0) return;
    final Paint paint = Paint()..style = PaintingStyle.fill;
    for (final _ConfettiParticle p in particles) {
      final double t = (progress * p.speed + p.yOffset) % 1.0;
      final double dx =
          (p.x + math.sin(t * math.pi * 2 * p.swayFreq) * p.swayAmp) *
          size.width;
      final double dy = t * (size.height + 24) - 12;
      final double angle = t * p.rotationSpeed * math.pi;

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(angle);
      paint.color = p.color.withValues(
        alpha: 0.9 * ((1 - progress) * 4).clamp(0, 1),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.55,
          ),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
