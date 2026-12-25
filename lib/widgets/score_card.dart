import '../edition.dart';

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../free/blueprints.dart';
import '../free/free_mesh.dart';
import '../free/hex_cup.dart';
import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../viewer/glb_3d_viewer.dart';
import 'neon_menu_button.dart';

const _cyan = Color(0xff69f0ff);
const _gold = Color(0xffffd379);
const _logo = AssetImage('docs/play/icon.png');

Future<ByteData> scoreCardPng(RenderRepaintBoundary boundary) async {
  final image = await boundary.toImage(pixelRatio: 3);
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.png))!;
  } finally {
    image.dispose();
  }
}

class ScorePreview extends StatefulWidget {
  const ScorePreview({
    super.key,
    required this.player,
    required this.modelId,
    required this.title,
    required this.score,
    required this.hex,
    this.seconds,
  }) : isCup = false;

  const ScorePreview.cup({
    super.key,
    required this.player,
    required this.hex,
    required this.score,
    this.seconds,
  }) : isCup = true,
       modelId = '',
       title = '';

  final bool isCup;
  final String player, modelId, title;
  final int score;
  final int? seconds;
  final bool hex;

  @override
  State<ScorePreview> createState() => _ScorePreviewState();
}

class _ScorePreviewState extends State<ScorePreview> {
  final _frame = GlobalKey();
  bool _sharing = false;
  bool _error = false;
  late final Future<GlbMeshData?> _model = _load();

  Future<GlbMeshData?> _load() async {
    if (widget.isCup) return (await FreeMesh.load(hexCup)).full;
    if (widget.hex) {
      final bp = blueprints.where((b) => b.id == widget.modelId).firstOrNull;
      if (bp != null) return (await FreeMesh.load(bp)).full;
    } else {
      final puzzle = kBuiltInPuzzles
          .where((p) => p.id == widget.modelId)
          .firstOrNull;
      if (puzzle != null) return GlbLoader.fromAsset(puzzle.glbAssetPath);
    }
    return null;
  }

  Future<void> _share() async {
    if (_sharing) return;
    GameFeedback.button(context);
    setState(() {
      _sharing = true;
      _error = false;
    });
    try {
      await precacheImage(_logo, context);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary =
          _frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final data = await scoreCardPng(boundary);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final box = context.findRenderObject()! as RenderBox;
      await SharePlus.instance.share(
        ShareParams(
          subject: appTitle,
          files: [
            XFile.fromData(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
              mimeType: 'image/png',
            ),
          ],
          fileNameOverrides: [
            widget.isCup
                ? '$appSlug-cup-${widget.score}.png'
                : '$appSlug-${widget.score}.png',
          ],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff020c14),
    appBar: AppBar(
      title: Text(
        widget.isCup
            ? context.tr('Kupayı paylaş', 'Share trophy')
            : context.tr('Skorunu paylaş', 'Share your score'),
      ),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: FutureBuilder<GlbMeshData?>(
            future: _model,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    Expanded(
                      child: FittedBox(
                        child: RepaintBoundary(
                          key: _frame,
                          child: MediaQuery.withNoTextScaling(
                            child: _ScoreCard(
                              entry: widget,
                              model: snapshot.data,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_error)
                      Text(
                        context.tr(
                          'Paylaşılamadı. Tekrar dene.',
                          'Could not share. Try again.',
                        ),
                      ),
                    const SizedBox(height: 12),
                    NeonMenuButton(
                      key: const ValueKey('send_score'),
                      label: context.tr('Paylaş', 'Share'),
                      icon: Icons.share_rounded,
                      highlighted: true,
                      neonColor: _cyan,
                      enabled: !_sharing,
                      onTap: _share,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.entry, required this.model});
  final ScorePreview entry;
  final GlbMeshData? model;

  @override
  Widget build(BuildContext context) {
    final title = entry.isCup
        ? context.tr('Altın Kupa', 'Gold Cup')
        : entry.title;
    final accent = entry.isCup
        ? _gold
        : entry.hex
        ? const Color(0xffbcadff)
        : _cyan;
    final logo = Image(
      image: _logo,
      width: 38,
      height: 38,
      filterQuality: FilterQuality.high,
    );
    return SizedBox(
      key: const ValueKey('score_card'),
      width: 360,
      height: 450,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.43),
            radius: .85,
            colors: [
              entry.hex ? const Color(0xff403676) : const Color(0xff105675),
              const Color(0xff071a30),
              const Color(0xff020a16),
            ],
          ),
        ),
        child: CustomPaint(
          painter: _OrbitLines(accent),
          child: DefaultTextStyle(
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            child: Column(
              children: [
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    logo,
                    const SizedBox(width: 9),
                    const Text(
                      appMasthead,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 166,
                  width: 260,
                  child: model == null
                      ? const Icon(
                          Icons.emoji_events_rounded,
                          color: _gold,
                          size: 100,
                        )
                      : IgnorePointer(
                          child: Glb3DViewer.fromMesh(
                            mesh: model!,
                            frontPreview: !entry.isCup && !entry.hex,
                            initialZoom: entry.isCup
                                ? 1.30
                                : entry.hex
                                ? 1.34
                                : 1.5,
                          ),
                        ),
                ),
                SizedBox(
                  height: 24,
                  width: 308,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${entry.hex ? "Hekzagram 3D" : "Nanogram 3D"}   ·   $title',
                      style: TextStyle(color: accent, fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  entry.seconds == null
                      ? entry.player
                      : '${entry.player}   ·   ${(entry.seconds! ~/ 60).toString().padLeft(2, '0')}:${(entry.seconds! % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 19, letterSpacing: 3),
                ),
                SizedBox(
                  width: 298,
                  height: 69,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${entry.score}',
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 64,
                        fontWeight: FontWeight.w900,
                        height: 1.04,
                        shadows: [
                          Shadow(color: Color(0x66ffb64a), blurRadius: 16),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  entry.isCup
                      ? context.tr('Kupayı kazandım!', 'I won the trophy!')
                      : context.tr(
                          'Hey, skoruma bak!',
                          'Hey, check out my score!',
                        ),
                  style: const TextStyle(fontSize: 17),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      entry.isCup
                          ? context.tr(
                              'Tüm bölümleri geçtim!',
                              'I cleared every level!',
                            )
                          : context.tr(
                              'Beni geçebilir misin?',
                              'Can you beat me?',
                            ),
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.isCup
                      ? context.tr('Yaşasın!', 'Hooray!')
                      : context.tr('İyi şanslar :)', 'Good luck :)'),
                  style: TextStyle(fontSize: 15, color: accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitLines extends CustomPainter {
  const _OrbitLines(this.accent);
  final Color accent;
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = accent.withValues(alpha: .38);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(8),
        const Radius.circular(20),
      ),
      line,
    );
    const center = Offset(180, 184);
    for (final width in [214.0, 250.0, 282.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: center, width: width, height: width * .21),
        line,
      );
    }
    line.color = accent.withValues(alpha: .7);
    for (var i = 0; i < 48; i++) {
      final t = math.pi * i / 24;
      final v = Offset(math.cos(t), math.sin(t) * .21);
      canvas.drawLine(
        center + v * 141,
        center + v * (i % 4 == 0 ? 149 : 145),
        line,
      );
    }
    canvas.drawLine(const Offset(70, 345), const Offset(290, 345), line);
  }

  @override
  bool shouldRepaint(_OrbitLines old) => old.accent != accent;
}
