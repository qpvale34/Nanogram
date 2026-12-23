import 'package:flutter/material.dart';

import '../l10n/language.dart';
import 'campaign.dart';
import 'motion.dart';

class IslandRouteBar extends StatelessWidget {
  const IslandRouteBar({
    super.key,
    required this.current,
    required this.selected,
    required this.onSelect,
  });
  final int current, selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final active = Island.of(current).index;
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          FractionallySizedBox(
            widthFactor: (islands.length - 1) / islands.length,
            child: LinearProgressIndicator(
              value: active / (islands.length - 1),
              color: const Color(0xff78e9d7),
              minHeight: 2,
              backgroundColor: Colors.white24,
            ),
          ),
          Row(
            children: [
              for (final island in islands)
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final i = island.index;
                      final done = current > island.last;
                      final locked = current < island.first;
                      final chosen = selected == i;
                      final color = locked ? Colors.white54 : island.tint;
                      return Semantics(
                        button: true,
                        selected: chosen,
                        label:
                            '${island.name(context)}, ${context.tr("Bölüm", "Level")} ${island.first}–${island.last}',
                        child: GestureDetector(
                          key: ValueKey('island_route_$i'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelect(i),
                          child: Center(
                            child: AnimatedContainer(
                              duration: quietMotion(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 250),
                              curve: Curves.easeOutCubic,
                              width: chosen ? 36 : 28,
                              height: chosen ? 36 : 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: chosen
                                    ? island.tint
                                    : const Color(0xff102438),
                                border: Border.all(
                                  width: chosen ? 2 : 1,
                                  color: chosen ? Colors.white : color,
                                ),
                                boxShadow: chosen
                                    ? [
                                        BoxShadow(
                                          color: island.tint.withValues(
                                            alpha: .32,
                                          ),
                                          blurRadius: 12,
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: !chosen && (locked || done)
                                  ? Icon(
                                      locked
                                          ? Icons.lock_rounded
                                          : Icons.check_rounded,
                                      size: 15,
                                      color: color,
                                    )
                                  : Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: chosen
                                            ? const Color(0xff071524)
                                            : color,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
