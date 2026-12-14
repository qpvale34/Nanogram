import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../viewer/glb_3d_viewer.dart';

/// Local playable creative. It never makes a network request or awards Premium.
Future<void> showPlayableAd(BuildContext context, String modelId) async {
  final random = Random(
    modelId.hashCode ^ DateTime.now().microsecondsSinceEpoch,
  );
  final pieces = [OreType.ruby, OreType.emerald, OreType.sapphire, OreType.gold]
    ..shuffle(random);
  final pattern = pieces.take(3).toList();
  final choices = pattern.toList()..shuffle(random);
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SequenceAd(pattern: pattern, choices: choices),
  );
}

class _SequenceAd extends StatefulWidget {
  const _SequenceAd({required this.pattern, required this.choices});
  final List<OreType> pattern, choices;
  @override
  State<_SequenceAd> createState() => _SequenceAdState();
}

class _SequenceAdState extends State<_SequenceAd> {
  int _matched = 0;
  bool _miss = false;
  bool get _done => _matched == widget.pattern.length;
  void _choose(OreType ore) {
    if (_done) return;
    GameFeedback.block(context);
    setState(() {
      _miss = ore != widget.pattern[_matched];
      if (!_miss) _matched++;
    });
  }

  @override
  Widget build(BuildContext context) {
    const ice = Color(0xff7cecff);
    const gold = Color(0xffffd471);
    final tr = context.tr;
    return Dialog(
      key: const ValueKey('playable_ad'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      backgroundColor: const Color(0xff09192c),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xff38708b)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 364),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('Oynanabilir test reklamı', 'Playable test ad'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('ad_close'),
                    tooltip: tr('Kapat', 'Close'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Text(
                tr('Kristal Dizisi', 'Crystal Sequence'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: gold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr(
                  'Üstteki diziyi soldan sağa kopyala.',
                  'Copy the top row from left to right.',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xff041021),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (final ore in widget.pattern)
                            Expanded(
                              child: AspectRatio(
                                aspectRatio: 1.2,
                                child: TrophyOreIcon(ore: ore),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (int i = 0; i < 3; i++)
                            Expanded(
                              child: AspectRatio(
                                aspectRatio: 1.2,
                                child: Container(
                                  margin: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: i == _matched
                                          ? ice
                                          : Colors.white24,
                                    ),
                                  ),
                                  child: i < _matched
                                      ? TrophyOreIcon(ore: widget.pattern[i])
                                      : i == _matched
                                      ? const Icon(Icons.add, color: ice)
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_done)
                FilledButton.icon(
                  key: const ValueKey('ad_done'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    tr('Başardın! Oyuna dön', 'Solved! Return to game'),
                  ),
                )
              else ...[
                Text(
                  _miss
                      ? tr('Tekrar dene', 'Try again')
                      : tr('Sıradaki kristali seç', 'Choose the next crystal'),
                  style: TextStyle(color: _miss ? gold : ice),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final ore in widget.choices)
                      Expanded(
                        child: IconButton(
                          key: ValueKey('ad_piece_${ore.name}'),
                          tooltip: context.localized(ore.label),
                          onPressed: () => _choose(ore),
                          icon: SizedBox.square(
                            dimension: 58,
                            child: TrophyOreIcon(ore: ore),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
