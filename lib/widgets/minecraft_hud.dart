import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';

class MinecraftOreCubeIcon extends StatelessWidget {
  const MinecraftOreCubeIcon({super.key, required this.ore, this.size = 24});

  final OreType? ore;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (ore == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF334155),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF94A3B8), width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          'X',
          style: TextStyle(
            color: const Color(0xFFF1F5F9),
            fontSize: size * 0.56,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
    }

    return CustomPaint(
      size: Size.square(size),
      painter: _OreCubePainter(ore: ore!),
    );
  }
}

class _OreCubePainter extends CustomPainter {
  _OreCubePainter({required this.ore});

  final OreType ore;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Path top = Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..lineTo(w * 0.92, h * 0.28)
      ..lineTo(w * 0.5, h * 0.50)
      ..lineTo(w * 0.08, h * 0.28)
      ..close();

    final Path left = Path()
      ..moveTo(w * 0.08, h * 0.28)
      ..lineTo(w * 0.5, h * 0.50)
      ..lineTo(w * 0.5, h * 0.94)
      ..lineTo(w * 0.08, h * 0.72)
      ..close();

    final Path right = Path()
      ..moveTo(w * 0.5, h * 0.50)
      ..lineTo(w * 0.92, h * 0.28)
      ..lineTo(w * 0.92, h * 0.72)
      ..lineTo(w * 0.5, h * 0.94)
      ..close();

    canvas.drawPath(top, Paint()..color = ore.topColor);
    canvas.drawPath(left, Paint()..color = ore.baseColor);
    canvas.drawPath(right, Paint()..color = ore.sideColor);

    final Paint vein = Paint()..color = ore.veinColor;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.22, h * 0.48, w * 0.12, h * 0.12),
      vein,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.62, h * 0.54, w * 0.12, h * 0.12),
      vein,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.44, h * 0.22, w * 0.12, h * 0.10),
      vein,
    );
  }

  @override
  bool shouldRepaint(covariant _OreCubePainter oldDelegate) =>
      oldDelegate.ore != ore;
}

class MinecraftStatusBars extends StatelessWidget {
  const MinecraftStatusBars({
    super.key,
    required this.placedCount,
    required this.totalCells,
    required this.alive,
  });

  final int placedCount;
  final int totalCells;
  final bool alive;

  @override
  Widget build(BuildContext context) {
    final int pct = totalCells == 0
        ? 0
        : ((placedCount / totalCells) * 100).round();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: alive ? const Color(0xFF334155) : const Color(0xFFEF4444),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                alive ? Icons.favorite_rounded : Icons.heart_broken_rounded,
                size: 16,
                color: alive
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF94A3B8),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  alive ? '1/1 CAN • TEK HATA = BOMBA' : '0/1 CAN • PATLADI!',
                  style: TextStyle(
                    color: alive
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFFFCA5A5),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$placedCount/$totalCells • %$pct',
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: totalCells == 0 ? 0 : placedCount / totalCells,
              minHeight: 8,
              backgroundColor: const Color(0xFF1E293B),
              valueColor: AlwaysStoppedAnimation<Color>(
                alive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MinecraftHotbar extends StatelessWidget {
  const MinecraftHotbar({
    super.key,
    required this.selectedOre,
    required this.remainingCounts,
    required this.onSelect,
  });

  final OreType? selectedOre;
  final Map<OreType, int> remainingCounts;
  final void Function(OreType? ore) onSelect;

  @override
  Widget build(BuildContext context) {
    final List<OreType?> slots = <OreType?>[
      OreType.ruby,
      OreType.gold,
      OreType.emerald,
      OreType.diamond,
      OreType.obsidian,
      null,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155), width: 1.5),
      ),
      child: Row(
        children: List<Widget>.generate(slots.length, (int index) {
          final OreType? ore = slots[index];
          final bool isSelected = selectedOre == ore;
          final int? count = ore == null ? null : (remainingCounts[ore] ?? 0);
          final String label = ore == null ? 'İşaret' : ore.shortLabel;

          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(ore),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E293B)
                      : const Color(0xFF0B1120),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? (ore?.topColor ?? const Color(0xFFFACC15))
                        : const Color(0xFF334155),
                    width: isSelected ? 2.0 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(left: 3),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 3),
                          child: Text(
                            count == null ? '∞' : '$count',
                            style: TextStyle(
                              color: count == 0
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFFF8FAFC),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    MinecraftOreCubeIcon(ore: ore, size: 22),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFFCBD5E1),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class MinecraftWalkPad extends StatefulWidget {
  const MinecraftWalkPad({super.key, required this.onMove});

  final void Function(double forward, double strafe) onMove;

  @override
  State<MinecraftWalkPad> createState() => _MinecraftWalkPadState();
}

class _MinecraftWalkPadState extends State<MinecraftWalkPad> {
  Offset _knobOffset = Offset.zero;

  void _updateFromLocal(Offset localPos) {
    const Offset center = Offset(44, 44);
    const double maxRadius = 28.0;
    final Offset delta = localPos - center;
    final double dist = delta.distance;
    final Offset clamped = dist > maxRadius
        ? delta * (maxRadius / dist)
        : delta;
    setState(() {
      _knobOffset = clamped;
    });
    final double strafe = (clamped.dx / maxRadius).clamp(-1.0, 1.0);
    final double forward = (-clamped.dy / maxRadius).clamp(-1.0, 1.0);
    widget.onMove(forward, strafe);
  }

  void _reset() {
    setState(() {
      _knobOffset = Offset.zero;
    });
    widget.onMove(0.0, 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (DragStartDetails d) => _updateFromLocal(d.localPosition),
      onPanUpdate: (DragUpdateDetails d) => _updateFromLocal(d.localPosition),
      onPanEnd: (_) => _reset(),
      onPanCancel: _reset,
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withValues(alpha: 0.72),
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFF64748B).withValues(alpha: 0.8),
            width: 2,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            const Positioned(
              top: 4,
              child: Icon(
                Icons.keyboard_arrow_up,
                color: Colors.white54,
                size: 18,
              ),
            ),
            const Positioned(
              bottom: 4,
              child: Icon(
                Icons.keyboard_arrow_down,
                color: Colors.white54,
                size: 18,
              ),
            ),
            const Positioned(
              left: 4,
              child: Icon(
                Icons.keyboard_arrow_left,
                color: Colors.white54,
                size: 18,
              ),
            ),
            const Positioned(
              right: 4,
              child: Icon(
                Icons.keyboard_arrow_right,
                color: Colors.white54,
                size: 18,
              ),
            ),
            Transform.translate(
              offset: _knobOffset,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
