import 'package:flutter/material.dart';

import '../l10n/language.dart';

// A completed later model from an older save cannot skip a missing predecessor.
bool canStartModel<T>(List<T> models, T target, bool Function(T) completed) {
  final index = models.indexOf(target);
  return index >= 0 && models.take(index).every(completed);
}

class StageHeading extends StatelessWidget {
  const StageHeading({
    super.key,
    required this.stage,
    required this.locked,
    required this.completed,
    required this.total,
  });
  final int stage, completed, total;
  final bool locked;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 4),
    child: Row(
      children: [
        if (locked) ...[
          Icon(
            Icons.lock_outline,
            size: 18,
            semanticLabel: context.tr('Kilitli', 'Locked'),
          ),
          const SizedBox(width: 6),
        ],
        Text(
          'Stage $stage',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: locked ? Colors.white60 : const Color(0xff68e7ff),
          ),
        ),
        const Spacer(),
        Text('$completed/$total'),
      ],
    ),
  );
}

String gameTime(int seconds) =>
    "${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}";

class StageTimer extends StatelessWidget {
  const StageTimer(this.elapsed, {super.key});
  final ValueNotifier<int> elapsed;
  @override
  Widget build(BuildContext context) => Positioned(
    left: 10,
    top: 10,
    child: IgnorePointer(
      child: Chip(
        avatar: const Icon(Icons.timer_outlined, size: 16),
        label: ValueListenableBuilder<int>(
          valueListenable: elapsed,
          builder: (context, value, child) =>
              Text(gameTime(value), key: const ValueKey('elapsed_time')),
        ),
      ),
    ),
  );
}

class RotationButton extends StatelessWidget {
  const RotationButton({
    super.key,
    required this.rotating,
    required this.onTap,
  });
  final bool rotating;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Positioned(
    top: 6,
    right: 6,
    child: IconButton.filledTonal(
      key: const ValueKey('rotation_toggle'),
      tooltip: rotating
          ? context.tr('Döndürmeyi durdur', 'Stop rotation')
          : context.tr('Döndürmeyi başlat', 'Start rotation'),
      onPressed: onTap,
      icon: Icon(rotating ? Icons.pause : Icons.rotate_right),
    ),
  );
}

class StageSelector extends StatelessWidget {
  const StageSelector({
    super.key,
    required this.stage,
    required this.level,
    required this.title,
    required this.previous,
    required this.next,
  });
  final int stage, level;
  final String title;
  final VoidCallback? previous, next;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        key: const ValueKey('prev_puzzle'),
        tooltip: context.tr('Önceki model', 'Previous model'),
        icon: const Icon(Icons.chevron_left),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 36, height: 48),
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: previous,
      ),
      Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Stage $stage · $level/3',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              context.localized(title),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 1.13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      IconButton(
        key: const ValueKey('next_puzzle'),
        tooltip: context.tr('Sonraki model', 'Next model'),
        icon: const Icon(Icons.chevron_right),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 36, height: 48),
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: next,
      ),
    ],
  );
}

typedef CupScore = ({
  int score,
  int seconds,
  int correct,
  int errors,
  bool demo,
});

class StageResult extends StatelessWidget {
  factory StageResult.cup(
    BuildContext context, {
    required CupScore result,
    required bool hex,
    bool classic = false,
    required int best,
    required VoidCallback onReplay,
    required VoidCallback onStages,
  }) => StageResult(
    cup: true,
    title:
        "${hex
            ? 'Hekzagram'
            : classic
            ? 'Nanogram'
            : 'Dihegram'} 3D · ${context.tr('Altın Kupa', 'Gold Cup')}",
    score: result.score,
    best: best,
    seconds: result.seconds,
    correct: result.correct,
    errors: result.errors,
    demo: result.demo,
    accent: const Color(0xffffd371),
    replayKey: hex ? const ValueKey('hex_replay') : null,
    nextKey: hex ? const ValueKey('hex_next') : null,
    onReplay: onReplay,
    onNext: onStages,
    nextLabel: context.tr('Aşamalar', 'Stages'),
  );

  final bool cup;
  const StageResult({
    super.key,
    required this.title,
    required this.score,
    required this.best,
    required this.seconds,
    required this.correct,
    required this.errors,
    required this.accent,
    required this.onReplay,
    required this.nextLabel,
    required this.onNext,
    this.demo = false,
    this.cup = false,
    this.replayKey,
    this.nextKey,
  });
  final String title, nextLabel;
  final int? score, best;
  final int seconds, correct, errors;
  final bool demo;
  final Key? replayKey, nextKey;
  final Color accent;
  final VoidCallback onReplay;
  final VoidCallback? onNext;
  @override
  Widget build(BuildContext context) => Positioned(
    left: 8,
    right: 8,
    bottom: 10,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xEE141824),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent, width: 1.4),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.auto_awesome_rounded, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFFDE68A),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (cup)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                context.tr(
                  'Skorların korundu. Aşamalar yeniden kilitlendi.',
                  'Your scores are saved. Stages are locked again.',
                ),
                style: const TextStyle(color: Color(0xffffdf94), fontSize: 13),
              ),
            ),
          if (score != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                context.tr(
                  'Senin skorun: $score   •   En yüksek skor: $best',
                  'Your score: $score   •   Best score: $best',
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          Text(
            demo
                ? '${gameTime(seconds)}  ·  ${context.tr('Hızlı çözüm', 'Quick solve')}'
                : '${gameTime(seconds)}  ·  ${context.tr('$correct doğru', '$correct correct')}  ·  ${context.tr('$errors hata', '$errors errors')}',
            style: const TextStyle(fontSize: 12),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.end,
            children: <Widget>[
              OutlinedButton(
                key: replayKey,
                onPressed: onReplay,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF93C5FD),
                  side: const BorderSide(color: Color(0xFF3B82F6)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  context.tr('Tekrar Oyna', 'Play Again'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (onNext != null)
                ElevatedButton(
                  key: nextKey,
                  onPressed: onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    nextLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
