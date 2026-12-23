import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/language.dart';
import '../services/game_audio.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/score_card.dart' show scoreCardPng;
import 'campaign.dart';
import 'cat.dart';
import 'league.dart';
import 'motion.dart';
import 'quests.dart';
import 'sharing.dart';

const _gold = Color(0xffffd77c);
const _mint = Color(0xff8ef1d8);
const _ink = Color(0xff081627);
const _cup = AssetImage('assets/nanodoku/paw_cup.png');
const _cats = AssetImage('assets/nanodoku/kittens.png');

class AwardPage extends StatefulWidget {
  const AwardPage(this.save, {super.key, this.trophy = false});
  final Campaign save;
  final bool trophy;

  static void open(
    BuildContext context,
    Campaign save, {
    bool trophy = false,
    bool finale = false,
  }) {
    if (trophy && save.unlocked <= islands.last.last) return;
    final route = MaterialPageRoute<void>(
      builder: (_) => AwardPage(save, trophy: trophy),
    );
    if (finale) {
      Navigator.pushReplacement(context, route);
    } else {
      GameAudio.play(trophy ? 'nano_prize' : 'nano_tap');
      Navigator.push(context, route);
    }
  }

  @override
  State<AwardPage> createState() => _AwardPageState();
}

class _AwardPageState extends State<AwardPage> {
  final _frame = GlobalKey();
  bool _busy = false;
  int _show = 0;
  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      Object? failure;
      await Future.wait([
        for (final asset in [_cats, if (widget.trophy) _cup])
          precacheImage(
            asset,
            context,
            onError: (error, stack) => failure = error,
          ),
      ]);
      if (failure != null) throw StateError('Missing card asset');
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final boundary =
          _frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final png = await scoreCardPng(boundary);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final points = League(widget.save).points;
      final message = widget.trophy
          ? context.tr(
              'Nanodoku’da 48 bölümü bitirip Altın Pati’yi kazandım!',
              'I cleared all 48 Nanodoku levels and won the Golden Paw!',
            )
          : context.tr(
              'Nanodoku’da $points puan topladım. Sıra sende!',
              'I scored $points in Nanodoku. Your turn!',
            );
      final box = context.findRenderObject()! as RenderBox;
      await SharePlus.instance.share(
        ShareParams(
          subject: 'Nanodoku',
          text: message,
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
          files: [
            XFile.fromData(
              png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
              mimeType: 'image/png',
            ),
          ],
          fileNameOverrides: [
            widget.trophy ? 'nanodoku-golden-paw.png' : 'nanodoku-score.png',
          ],
        ),
      );
    } catch (_) {
      if (mounted) shareError(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trophy = widget.trophy;
    final celebrate = trophy && !quietMotion(context);
    return Scaffold(
      backgroundColor: _ink,
      appBar: AppBar(
        backgroundColor: _ink,
        title: Text(
          trophy
              ? context.tr('Tebrikler!', 'Congratulations!')
              : context.tr('Skor kartım', 'My scorecard'),
        ),
        actions: [
          if (celebrate)
            IconButton(
              tooltip: context.tr('Tekrar kutla', 'Celebrate again'),
              icon: const Icon(Icons.celebration_rounded, color: _gold),
              onPressed: () {
                GameAudio.play('nano_prize');
                setState(() => _show++);
              },
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (_, box) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 8),
                          RepaintBoundary(
                            key: _frame,
                            child: AwardCard(widget.save, trophy: trophy),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            key: const ValueKey('nano_send_card'),
                            style: FilledButton.styleFrom(
                              backgroundColor: trophy ? _gold : _mint,
                              foregroundColor: _ink,
                              minimumSize: const Size(0, 50),
                            ),
                            onPressed: _busy ? null : _share,
                            icon: const Icon(Icons.share_rounded),
                            label: Text(
                              trophy
                                  ? context.tr('Kupamı paylaş', 'Share trophy')
                                  : context.tr('Skorumu paylaş', 'Share score'),
                            ),
                          ),
                          if (trophy)
                            TextButton.icon(
                              key: const ValueKey('nano_next'),
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.explore_rounded,
                                color: _mint,
                              ),
                              label: Text(
                                context.tr('Adalara dön', 'Back to islands'),
                                style: const TextStyle(color: _mint),
                              ),
                            ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (celebrate)
            RepaintBoundary(child: ConfettiOverlay(key: ValueKey(_show))),
        ],
      ),
    );
  }
}

class AwardCard extends StatelessWidget {
  const AwardCard(this.save, {super.key, required this.trophy});
  final Campaign save;
  final bool trophy;

  @override
  Widget build(BuildContext context) {
    final points = League(save).points;
    final journal = CatJournal(save);
    final level = save.unlocked;
    final cleared = (level - 1).clamp(0, 48);
    final stars = List.generate(
      48,
      (i) => save.stars(i + 1),
    ).fold<int>(0, (a, b) => a + b);
    final accent = trophy ? _gold : _mint;
    return ColoredBox(
      color: _ink,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
        decoration: BoxDecoration(
          border: Border.all(color: accent.withValues(alpha: .7), width: 1.5),
          borderRadius: BorderRadius.circular(30),
          gradient: RadialGradient(
            center: const Alignment(0, -.36),
            radius: .8,
            colors: [
              trophy ? const Color(0xff866136) : const Color(0xff197471),
              const Color(0xff1a3449),
              const Color(0xff101e35),
            ],
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.pets_rounded, color: accent, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'NANODOKU',
                  style: TextStyle(
                    fontSize: 15,
                    letterSpacing: 2.6,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 184,
              width: 300,
              child: CustomPaint(
                painter: _Sunburst(accent),
                child: Center(
                  child: trophy
                      ? const Image(
                          image: _cup,
                          height: 178,
                          filterQuality: FilterQuality.medium,
                        )
                      : Tabby(
                          index: journal.favorite ?? Island.of(level).index,
                          size: 160,
                          charm: journal.charm,
                          wings: journal.wings,
                          mask: journal.mask,
                          earrings: journal.earrings,
                        ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                save.label(context),
                maxLines: 1,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                trophy
                    ? context.tr('Altın Pati', 'Golden Paw')
                    : context.tr('$points puan', '$points points'),
                style: TextStyle(
                  color: accent,
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (trophy) ...[
              Text(
                context.tr(
                  '6 adadaki tüm kedileri kurtardın!',
                  'You rescued the cats on all 6 islands!',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final island in islands)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Tabby(index: island.index, size: 39),
                      ),
                  ],
                ),
              ),
            ] else
              Text(
                level > 48
                    ? context.tr(
                        'Sonsuz mod · Bölüm $level',
                        'Endless · Level $level',
                      )
                    : Island.of(level).name(context),
              ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: Colors.black26,
              ),
              child: Row(
                children: [
                  _stat('$cleared/48', context.tr('Bölüm', 'Levels')),
                  _stat('$stars/144', context.tr('Yıldız', 'Stars')),
                  if (trophy)
                    _stat('$points', context.tr('Puan', 'Points'))
                  else
                    _stat('${journal.yarn}', context.tr('Yumak', 'Yarn')),
                ],
              ),
            ),
            if (trophy)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  context.tr('Sonsuz mod açıldı', 'Endless mode unlocked'),
                  style: const TextStyle(
                    color: _mint,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    ),
  );
}

class _Sunburst extends CustomPainter {
  const _Sunburst(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width * .48, 137.0);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1, .68);
    final ray = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: .52), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius));
    for (int i = 0; i < 24; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: radius),
        i * math.pi / 12,
        .10,
        true,
        ray,
      );
    }
    canvas.restore();
    for (final x in [-1, 1]) {
      for (var i = 0; i < 4; i++) {
        final pos =
            center + Offset(x * radius * (i.isEven ? .78 : .91), i * 38 - 56);
        final w = i.isEven ? 6.0 : 3.5;
        final path = Path()
          ..moveTo(0, -w * 1.7)
          ..lineTo(w * .23, -w * .2)
          ..lineTo(w, 0)
          ..lineTo(w * .23, w * .2)
          ..lineTo(0, w * 1.7)
          ..lineTo(-w * .23, w * .2)
          ..lineTo(-w, 0)
          ..lineTo(-w * .23, -w * .2)
          ..close();
        canvas.drawPath(path.shift(pos), Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_Sunburst oldDelegate) => color != oldDelegate.color;
}

class ScoreActions extends StatelessWidget {
  const ScoreActions(this.league, {super.key, required this.onClear});
  final League league;
  final VoidCallback onClear;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        key: const ValueKey('nano_share_score'),
        tooltip: context.tr('Skorumu paylaş', 'Share score'),
        icon: const Icon(Icons.ios_share_rounded, size: 20, color: _mint),
        onPressed: () => AwardPage.open(context, league.save),
      ),
      IconButton(
        key: const ValueKey('nano_clear_score'),
        tooltip: context.tr('Puanımı sil', 'Delete score'),
        icon: const Icon(Icons.delete_outline_rounded, size: 21),
        onPressed: league.points == 0
            ? null
            : () async {
                final cleared = await confirmClearScore(context, league);
                if (cleared && context.mounted) onClear();
              },
      ),
    ],
  );
}
