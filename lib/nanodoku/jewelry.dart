part of 'cat.dart';

class Earring extends StatelessWidget {
  const Earring(this.index, this.size, {super.key});
  final int index;
  final double size;
  @override
  Widget build(BuildContext context) {
    if (index == 0) {
      return Icon(Icons.block_rounded, size: size, color: Colors.white54);
    }
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GemPainter(index)),
    );
  }
}

const _goldEdge = Color(0xffffdb81);

class _GemPainter extends CustomPainter {
  const _GemPainter(this.index);
  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width);
    const center = Offset(.5, .585);
    const colors = [
      Colors.transparent,
      Color(0xfffff9f1),
      _goldEdge,
      Color(0xff00cda0),
      Color(0xffffbf21),
      Color(0xffff385f),
    ];
    final tint = colors[index];
    final shadow = Paint()
      ..color = const Color(0x90241115)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .145;
    final gold = Paint()
      ..color = _goldEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = .085;
    final path = Path();
    switch (index) {
      case 3:
        path.moveTo(.5, .18);
        path.lineTo(.84, .54);
        path.lineTo(.5, .98);
        path.lineTo(.16, .54);
        path.close();
      case 4:
        path.moveTo(.5, .12);
        path.lineTo(.65, .41);
        path.lineTo(.97, .46);
        path.lineTo(.74, .67);
        path.lineTo(.8, .96);
        path.lineTo(.5, .83);
        path.lineTo(.20, .96);
        path.lineTo(.26, .67);
        path.lineTo(.03, .46);
        path.lineTo(.35, .41);
        path.close();
      case 5:
        path.moveTo(.5, .17);
        path.cubicTo(-.58, 1.18, 1.58, 1.18, .5, .17);
      default:
        path.addOval(Rect.fromCircle(center: center, radius: .34));
    }
    canvas.drawPath(path, shadow);
    if (index != 2) {
      canvas.drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.35, -.38),
            radius: .73,
            colors: [
              Colors.white,
              tint,
              Color.lerp(tint, const Color(0xff41142c), .62)!,
            ],
            stops: const [0, .38, 1],
          ).createShader(path.getBounds()),
      );
    }
    canvas.drawPath(path, gold);
    canvas.drawCircle(const Offset(.5, .129), .108, Paint()..color = _goldEdge);
    canvas.drawCircle(
      const Offset(.47, .10),
      .05,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_GemPainter old) => old.index != index;
}

class _CollarPainter extends CustomPainter {
  const _CollarPainter(this.charm);
  final int charm;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width);
    final tint = charms[charm].$2;
    final ribbon = Path()
      ..moveTo(.28, .74)
      ..quadraticBezierTo(.5, .89, .72, .74)
      ..lineTo(.69, .84)
      ..quadraticBezierTo(.50, .943, .31, .84)
      ..close();
    if (charm == 6) {
      for (final side in [-1, 1]) {
        canvas.save();
        canvas.translate(.5, .89);
        canvas.scale(side.toDouble(), 1);
        final loop = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(.27, -.20, .235, .02)
          ..quadraticBezierTo(.23, .158, 0, 0);
        canvas.drawPath(
          loop,
          Paint()
            ..shader = LinearGradient(
              colors: [const Color(0xff911633), tint, const Color(0xffffa6ad)],
            ).createShader(loop.getBounds()),
        );
        canvas.drawPath(
          loop,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = _goldEdge
            ..strokeWidth = .009,
        );
        canvas.restore();
      }
      return;
    }
    canvas.drawPath(
      ribbon,
      Paint()..color = Color.lerp(tint, Colors.black, .35)!,
    );
    canvas.drawPath(
      ribbon,
      Paint()
        ..color = _goldEdge
        ..style = PaintingStyle.stroke
        ..strokeWidth = .012,
    );
  }

  @override
  bool shouldRepaint(_CollarPainter old) => old.charm != charm;
}
