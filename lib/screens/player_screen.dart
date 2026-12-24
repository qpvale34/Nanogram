import 'package:flutter/material.dart';

import '../l10n/language.dart';

import 'package:flutter/services.dart';

import '../services/game_feedback.dart';

export 'leaderboard_screen.dart';

String _normalizeName(String input, {required bool isEnglish}) {
  final letters = isEnglish
      ? RegExp('[^A-Za-z]')
      : RegExp('[^A-PR-VYZÇĞİÖŞÜa-pr-vyzçğıöşü]');
  final filtered = input.replaceAll(letters, '');
  final text = isEnglish
      ? filtered
      : filtered.replaceAll('i', 'İ').replaceAll('ı', 'I');
  return text.toUpperCase().split('').take(5).join();
}

Future<String?> askPlayerName(BuildContext context, {String previous = ''}) {
  final isEnglish = context.isEnglish;
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierColor: const Color(0xCC020C14),
    builder: (dialogContext) => _PlayerNameDialog(
      initialName: _normalizeName(previous, isEnglish: isEnglish),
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

  late final TextEditingController _controller;
  late String _name;

  @override
  void initState() {
    super.initState();
    _name = widget.initialName;
    _controller = TextEditingController(text: _name);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onClear() {
    GameFeedback.button(context);
    _controller.clear();
    setState(() {
      _name = '';
    });
  }

  void _onSubmit() {
    if (_name.length < _minLength || _name.length > _maxLength) return;
    GameFeedback.button(context);
    Navigator.of(context).pop(_name);
  }

  @override
  Widget build(BuildContext context) {
    const cyan = Color(0xFF53DFF6);
    final isValid = _name.length >= _minLength && _name.length <= _maxLength;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 344),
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
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      color: cyan,
                      size: 26,
                    ),
                    const SizedBox(width: 10),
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
                      visualDensity: VisualDensity.compact,
                      tooltip: context.tr('Kapat', 'Close'),
                      icon: const Icon(Icons.close, color: Color(0xFF8ECAD8)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    context.tr(
                      'Adını yaz (3–5 harf)',
                      'Enter your name (3–5 letters)',
                    ),
                    style: const TextStyle(
                      color: Color(0xFF9EDAE6),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('player_name'),
                  controller: _controller,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    TextInputFormatter.withFunction((oldValue, next) {
                      if (!next.composing.isCollapsed) return next;
                      final english = context.isEnglish;
                      String clean(String text) =>
                          _normalizeName(text, isEnglish: english);
                      final name = clean(next.text);
                      final cursor = next.selection.isValid
                          ? clean(
                              next.text.substring(
                                0,
                                next.selection.extentOffset,
                              ),
                            ).length
                          : name.length;
                      return TextEditingValue(
                        text: name,
                        selection: TextSelection.collapsed(offset: cursor),
                      );
                    }),
                  ],
                  onChanged: (value) => setState(
                    () => _name = _normalizeName(
                      value,
                      isEnglish: context.isEnglish,
                    ),
                  ),
                  onSubmitted: (_) => _onSubmit(),
                  style: const TextStyle(
                    color: Color(0xFFE4FCFF),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.0,
                  ),
                  cursorColor: cyan,
                  decoration: InputDecoration(
                    hintText: context.tr('örn. ADA', 'e.g. MAX'),
                    hintStyle: TextStyle(
                      color: const Color(0xFF9EDAE6).withValues(alpha: 0.45),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.0,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF071A26),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    suffixIcon: _name.isNotEmpty
                        ? IconButton(
                            onPressed: _onClear,
                            tooltip: context.tr('Temizle', 'Clear'),
                            icon: const Icon(
                              Icons.clear,
                              color: Color(0xFF8ECAD8),
                              size: 20,
                            ),
                          )
                        : null,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: cyan.withValues(alpha: 0.45),
                        width: 1.2,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: cyan, width: 1.6),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${_name.length}/$_maxLength',
                    style: TextStyle(
                      color: isValid
                          ? cyan
                          : const Color(0xFF9EDAE6).withValues(alpha: 0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    key: const ValueKey('player_submit'),
                    onPressed: isValid ? _onSubmit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cyan,
                      foregroundColor: const Color(0xFF04111C),
                      disabledBackgroundColor: cyan.withValues(alpha: 0.2),
                      disabledForegroundColor: const Color(0xFF9EDAE6)
                          .withValues(alpha: 0.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    child: Text(context.tr('BAŞLA', 'START')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
