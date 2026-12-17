import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../viewer/glb_3d_viewer.dart';

export 'leaderboard_screen.dart';

const List<String> _kTurkishAlphabet = <String>[
  'A',
  'B',
  'C',
  'Ç',
  'D',
  'E',
  'F',
  'G',
  'Ğ',
  'H',
  'I',
  'İ',
  'J',
  'K',
  'L',
  'M',
  'N',
  'O',
  'Ö',
  'P',
  'R',
  'S',
  'Ş',
  'T',
  'U',
  'Ü',
  'V',
  'Y',
  'Z',
];

const List<String> _kEnglishAlphabet = <String>[
  'A',
  'B',
  'C',
  'D',
  'E',
  'F',
  'G',
  'H',
  'I',
  'J',
  'K',
  'L',
  'M',
  'N',
  'O',
  'P',
  'Q',
  'R',
  'S',
  'T',
  'U',
  'V',
  'W',
  'X',
  'Y',
  'Z',
];

String _toTurkishUpper(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    if (ch == 'i') {
      buffer.write('İ');
    } else if (ch == 'ı') {
      buffer.write('I');
    } else {
      buffer.write(ch.toUpperCase());
    }
  }
  return buffer.toString();
}

String _normalizeInitialName(String previous, {bool isEnglish = false}) {
  final upper = isEnglish
      ? previous.trim().toUpperCase()
      : _toTurkishUpper(previous.trim());
  // Changing the keyboard must not change a returning player's save key.
  final alphabet = {..._kEnglishAlphabet, ..._kTurkishAlphabet};
  final filtered = upper.runes
      .map(String.fromCharCode)
      .where(alphabet.contains)
      .take(5)
      .join();
  return filtered;
}

Future<String?> askPlayerName(BuildContext context, {String previous = ''}) {
  final isEnglish = context.isEnglish;
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierColor: const Color(0xCC020C14),
    builder: (dialogContext) => _PlayerNameDialog(
      initialName: _normalizeInitialName(previous, isEnglish: isEnglish),
    ),
  );
}

class _PlayerNameDialog extends StatefulWidget {
  const _PlayerNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_PlayerNameDialog> createState() => _PlayerNameDialogState();
}

class _PlayerNameDialogState extends State<_PlayerNameDialog> {
  static const int _minLength = 3;
  static const int _maxLength = 5;

  late String _name = widget.initialName;

  void _onLetterTap(String letter) {
    if (_name.length >= _maxLength) return;
    GameFeedback.button(context);
    setState(() {
      _name += _toTurkishUpper(letter);
    });
  }

  void _onBackspace() {
    if (_name.isEmpty) return;
    GameFeedback.button(context);
    setState(() {
      final runes = _name.runes.toList();
      runes.removeLast();
      _name = String.fromCharCodes(runes);
    });
  }

  void _onSubmit() {
    if (_name.length < _minLength) return;
    GameFeedback.button(context);
    Navigator.of(context).pop(_name);
  }

  String _puzzleIdForIndex(int index) {
    return kBuiltInPuzzles[index % kBuiltInPuzzles.length].id;
  }

  @override
  Widget build(BuildContext context) {
    const cyan = Color(0xFF53DFF6);
    final canSubmit = _name.length >= _minLength && _name.length <= _maxLength;
    final chars = _name.runes.map(String.fromCharCode).toList();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 344, maxHeight: 580),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0E2D3D), Color(0xFF04111C)],
            ),
            border: Border.all(color: cyan.withValues(alpha: 0.6), width: 1.5),
            boxShadow: [
              BoxShadow(color: cyan.withValues(alpha: 0.22), blurRadius: 20),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('OYUNCU ADI', 'PLAYER NAME'),
                        style: const TextStyle(
                          color: Color(0xFFE4FCFF),
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          shadows: [Shadow(color: cyan, blurRadius: 10)],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        GameFeedback.button(context);
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.close, color: Color(0xFF8ECAD8)),
                      visualDensity: VisualDensity.compact,
                      tooltip: context.tr('Kapat', 'Close'),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr(
                    '3–5 harfli adını küplerle yaz',
                    'Spell your 3–5 letter name with cubes',
                  ),
                  style: const TextStyle(
                    color: Color(0xFF9EDAE6),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(_maxLength, (index) {
                    final hasChar = index < chars.length;
                    final letter = hasChar ? chars[index] : '';
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _OreLetterCube(
                        letter: letter,
                        puzzleId: _puzzleIdForIndex(index),
                        size: 46,
                        filled: hasChar,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children:
                      (context.isEnglish
                              ? _kEnglishAlphabet
                              : _kTurkishAlphabet)
                          .asMap()
                          .entries
                          .map((entry) {
                            final index = entry.key;
                            final letter = entry.value;
                            return InkWell(
                              key: ValueKey<String>('letter_$letter'),
                              onTap: () => _onLetterTap(letter),
                              borderRadius: BorderRadius.circular(10),
                              child: _OreLetterCube(
                                letter: letter,
                                puzzleId: _puzzleIdForIndex(index),
                                size: 42,
                                filled: true,
                              ),
                            );
                          })
                          .toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _name.isEmpty ? null : _onBackspace,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE4FCFF),
                          side: BorderSide(color: cyan.withValues(alpha: 0.45)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.backspace_outlined, size: 18),
                        label: Text(
                          context.tr('SİL', 'DEL'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        key: const ValueKey<String>('player_submit'),
                        onPressed: canSubmit ? _onSubmit : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cyan,
                          foregroundColor: const Color(0xFF03141F),
                          disabledBackgroundColor: cyan.withValues(alpha: 0.2),
                          disabledForegroundColor: const Color(0xFF7CA7B3),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(
                          context.tr('ONAYLA', 'CONFIRM'),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OreLetterCube extends StatelessWidget {
  const _OreLetterCube({
    required this.letter,
    required this.puzzleId,
    required this.size,
    required this.filled,
  });

  final String letter;
  final String puzzleId;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    const cyan = Color(0xFF53DFF6);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: filled
            ? const Color(0xFF0A2433)
            : const Color(0xFF061621).withValues(alpha: 0.75),
        border: Border.all(
          color: filled
              ? cyan.withValues(alpha: 0.65)
              : cyan.withValues(alpha: 0.22),
          width: 1.2,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: filled ? 0.88 : 0.22,
            child: SizedBox(
              width: size - 4,
              height: size - 4,
              child: TrophyOreIcon(
                ore: OreType
                    .values[letter.isEmpty ? 0 : letter.codeUnitAt(0) % 10],
                puzzleId: puzzleId,
              ),
            ),
          ),
          if (letter.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xAA020C14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                letter,
                style: const TextStyle(
                  color: Color(0xFFF3FDFF),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                  shadows: [
                    Shadow(
                      color: Color(0xFF000000),
                      offset: Offset(0, 1.2),
                      blurRadius: 3,
                    ),
                    Shadow(color: cyan, blurRadius: 6),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
