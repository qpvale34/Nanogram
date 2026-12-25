import 'package:flutter/material.dart';

import '../services/studio_shop.dart';
import 'stage_controls.dart';
import 'workbench_board.dart';

class StudioDetailPreview extends StatelessWidget {
  const StudioDetailPreview({super.key, required this.item});

  final Studio item;

  @override
  Widget build(BuildContext context) {
    return switch (item) {
      Studio.clockStandard => const Chip(
        avatar: Icon(Icons.timer_outlined, size: 16),
        label: Text('01:24'),
      ),
      Studio.clockNeon => const StageTimerBadge(
        skin: Studio.clockNeon,
        child: Text(
          '01:24',
          style: TextStyle(
            color: Color(0xFF67E8F9),
            fontWeight: FontWeight.w800,
            fontSize: 13,
            letterSpacing: 0.8,
          ),
        ),
      ),
      Studio.clockGold => const StageTimerBadge(
        skin: Studio.clockGold,
        child: Text(
          '01:24',
          style: TextStyle(
            color: Color(0xFFFDE68A),
            fontWeight: FontWeight.w800,
            fontSize: 13,
            letterSpacing: 0.6,
          ),
        ),
      ),
      Studio.clockIce => const StageTimerBadge(
        skin: Studio.clockIce,
        child: Text(
          '01:24',
          style: TextStyle(
            color: Color(0xFFE0F2FE),
            fontWeight: FontWeight.w700,
            fontSize: 13,
            letterSpacing: 0.6,
          ),
        ),
      ),
      Studio.benchStandard ||
      Studio.benchCarbon ||
      Studio.benchCopper ||
      Studio.benchJade => ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 120,
          height: 54,
          child: CustomPaint(painter: EsdMatSurfacePainter(skin: item)),
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}
