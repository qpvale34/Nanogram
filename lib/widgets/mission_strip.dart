import 'package:flutter/material.dart';

import '../models/trophy_mission.dart';

class MissionStrip extends StatelessWidget {
  const MissionStrip({
    super.key,
    required this.mission,
    required this.accentColor,
    this.cueText,
  });

  final TrophyMission mission;
  final Color accentColor;
  final String? cueText;

  @override
  Widget build(BuildContext context) {
    final completed = mission.isCompleted;
    final pillColor = completed ? const Color(0xFF17BF63) : accentColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF141821),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: completed
              ? const Color(0xFF17BF63).withValues(alpha: 0.45)
              : const Color(0xFF282E3D),
          width: 1,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x66000000),
            offset: Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Text(
            mission.stageLabel,
            style: TextStyle(
              color: accentColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '·',
              style: TextStyle(
                color: Color(0xFF626C84),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              cueText != null ? '${mission.title} · $cueText' : mission.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFE2E6F0),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: pillColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: pillColor.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: Text(
              completed ? '✓ ${mission.progressLabel}' : mission.progressLabel,
              style: TextStyle(
                color: pillColor,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
