import 'package:flutter/material.dart';

import 'campaign.dart';
import 'masquerade.dart';

part 'jewelry.dart';

const charms = [
  (Icons.block_rounded, Color(0xff98aec4)),
  (Icons.favorite_rounded, Color(0xffff749b)),
  (Icons.ac_unit_rounded, Color(0xff64eaff)),
  (Icons.local_florist_rounded, Color(0xffffab74)),
  (Icons.nightlight_round, Color(0xffbe95ff)),
  (Icons.diamond_rounded, Color(0xffffd368)),
  (Icons.star_rounded, Color(0xffff5880)),
];

class Pendant extends StatelessWidget {
  const Pendant(this.index, this.size, {super.key});
  final int index;
  final double size;
  @override
  Widget build(BuildContext context) {
    final (icon, tint) = charms[index];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-.3, -.55),
          radius: .95,
          colors: [
            Color.lerp(tint, Colors.white, .6)!,
            tint,
            Color.lerp(tint, Colors.black, .28)!,
          ],
        ),
        border: Border.all(color: const Color(0xffffedb4), width: size * .065),
        boxShadow: [
          BoxShadow(
            color: Colors.black38,
            blurRadius: size * .15,
            offset: Offset(0, size * .07),
          ),
        ],
      ),
      child: Icon(icon, color: const Color(0xff182437), size: size * .65),
    );
  }
}

class WingPainter extends CustomPainter {
  const WingPainter(this.style);
  final int style;

  @override
  void paint(Canvas canvas, Size size) {
    final colors = switch (style) {
      2 => const [Color(0xfffff6bd), Color(0xffffba3d), Color(0xffe46628)],
      3 => const [Color(0xfff1ccff), Color(0xffb17ef8), Color(0xff6841c5)],
      4 => const [Color(0xffcaffdd), Color(0xff33d9bd), Color(0xff1467ac)],
      5 => const [Color(0xffffe5fa), Color(0xffff81ba), Color(0xffa33473)],
      _ => const [Colors.white, Color(0xffa2e8ff), Color(0xff559bea)],
    };
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(50, 50);
      canvas.scale(side, 1);
      for (var i = 2; i >= 0; i--) {
        canvas.save();
        canvas.translate(24, 8);
        final factor = i == 0
            ? 1.0
            : i == 1
            ? .60
            : .49;
        canvas.scale(factor, factor);
        canvas.rotate(i * (style >= 3 ? .71 : .54));
        final plume = Path()
          ..moveTo(-8, 3)
          ..cubicTo(0, -16, 16, -18, 24, -36)
          ..cubicTo(27, -10, 16, 5, -8, 9)
          ..close();
        final shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: colors,
        ).createShader(plume.getBounds());
        canvas.drawPath(plume, Paint()..shader = shader);
        canvas.drawPath(
          plume,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = colors.first,
        );
        canvas.drawPath(
          Path()
            ..moveTo(0, 4)
            ..quadraticBezierTo(15, -7, 20, -22),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = colors.first,
        );
        canvas.restore();
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(WingPainter old) => old.style != style;
}

/// One cached 3×2 atlas for the island, collection and every board cell.
class Tabby extends StatelessWidget {
  const Tabby({
    super.key,
    this.size = 32,
    this.happy = false,
    this.closeUp = false,
    this.index = 0,
    this.charm = 0,
    this.wings = 0,
    this.mask = 0,
    this.earrings = 0,
  });
  final double size;
  final bool happy;
  final bool closeUp;
  final int index, charm, wings, mask, earrings;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (wings > 0) CustomPaint(painter: WingPainter(wings)),
        // Keep all accessories in the same coordinate space as the face.
        Transform.scale(
          scale: wings > 0 ? (closeUp ? .78 : .66) : 1,
          alignment: const Alignment(0, .25),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (charm > 0) CustomPaint(painter: _CollarPainter(charm)),
              Transform.scale(
                scale: charm > 0 ? .89 : 1,
                alignment: Alignment.topCenter,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRect(
                      child: OverflowBox(
                        minWidth: size * 3,
                        maxWidth: size * 3,
                        minHeight: size * 2,
                        maxHeight: size * 2,
                        alignment: Alignment(
                          index % 3 - 1.0,
                          index % 6 < 3 ? -1 : 1,
                        ),
                        child: Image.asset(
                          index < 6
                              ? 'assets/nanodoku/kittens.png'
                              : 'assets/nanodoku/endless_kittens.png',
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),

                    if (mask > 0) CustomPaint(painter: MaskPainter(mask)),
                    if (earrings > 0)
                      for (final x in [.096, .904])
                        Positioned(
                          left: size * (x - .063),
                          top: size * .245,
                          child: Earring(earrings, size * .126),
                        ),
                  ],
                ),
              ),
              if (charm > 0)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Pendant(charm, size * .176),
                ),
            ],
          ),
        ),
        if (happy)
          Align(
            alignment: Alignment.topRight,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: const Color(0xffffef97),
              size: size * .33,
              shadows: const [Shadow(blurRadius: 4, color: Colors.orange)],
            ),
          ),
      ],
    ),
  );
}

class IslandPortrait extends StatelessWidget {
  const IslandPortrait({
    super.key,
    required this.island,
    this.companion,
    required this.height,
    required this.charm,
    this.wings = 0,
    this.mask = 0,
    this.earrings = 0,
  });
  final Island island;
  final int? companion;
  final double height;
  final int charm, wings, mask, earrings;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Center(
      child: AspectRatio(
        aspectRatio: 1.5,
        child: LayoutBuilder(
          builder: (_, box) => Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                island.portrait,
                semanticLabel: catRoster[companion ?? island.index].cat,
              ),
              Align(
                alignment: const Alignment(0, .64),
                child: FractionallySizedBox(
                  widthFactor: .48,
                  heightFactor: .09,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: const [
                        BoxShadow(blurRadius: 6, color: Colors.black38),
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topCenter,
                child: Tabby(
                  index: companion ?? island.index,
                  size: box.maxHeight * .88,
                  charm: charm,
                  wings: wings,
                  mask: mask,
                  earrings: earrings,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
