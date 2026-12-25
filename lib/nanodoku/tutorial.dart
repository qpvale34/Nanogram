part of 'screen.dart';

/// Practice is isolated from all campaign saves, time records and lives.
class NanoTutorial extends StatefulWidget {
  const NanoTutorial({super.key});
  @override
  State<NanoTutorial> createState() => _NanoTutorialState();
}

class _NanoTutorialState extends State<NanoTutorial> {
  final board = NanodokuBoard.forLevel(3);
  final cats = <int>{};
  final crosses = <int>{};
  int step = 0;
  bool retry = false;
  bool get finished => cats.length == board.size;
  bool get marking => step == 1 || step == 2;
  int get target {
    if (finished) return -1;
    if (!marking) return board.hint(cats)!.cell;
    final n = board.size, first = cats.first;
    final col = first % n, row = first ~/ n;
    final x = col == 0 ? 1 : col - 1;
    if (step == 1) return row * n + x;
    return (row == 0 ? 1 : row - 1) * n + x;
  }

  String instruction(BuildContext context) {
    if (finished) {
      return context.tr(
        'Hepsini buldun! Gerçek oyunda üç canın var.',
        'You found them all! You get three hearts in the game.',
      );
    }
    if (step == 0) {
      return context.tr(
        'Her renkte bir kedi var. Tek bloklu bölgeye çift dokun.',
        'One cat per color. Double tap the single-block region.',
      );
    }
    if (step == 1) {
      return context.tr(
        'Aynı satır ve sütunda başka kedi olamaz. Parlayan bloğa bir kez dokun.',
        'No other cat can share this row or column. Tap the glowing tile once.',
      );
    }
    if (step == 2) {
      return context.tr(
        'Kediler çaprazda da birbirine değemez. Parlayan bloğu X ile işaretle.',
        'Cats cannot touch diagonally either. Tap the glowing tile to mark X.',
      );
    }
    final group = board.hint(cats)!.group;
    return [
      context.tr(
        'Bu renkte tek aday kaldı. Çift dokun.',
        'Only one tile left for this color. Double tap it.',
      ),
      context.tr(
        'Bu satırda tek aday kaldı. Çift dokun.',
        'Only one tile left in this row. Double tap it.',
      ),
      context.tr(
        'Bu sütunda tek aday kaldı. Çift dokun.',
        'Only one tile left in this column. Double tap it.',
      ),
    ][group];
  }

  void move(int i, bool place) {
    if (finished) return;
    setState(() {
      retry = i != target || place == marking;
      if (retry) return;
      GameFeedback.confirmPlacement(
        context,
        cue: place ? 'nano_place_0' : 'nano_mark',
      );
      if (place) cats.add(i);
      for (int j = 0; j < board.regions.length; j++) {
        if (step == 1 &&
            (j ~/ board.size == i ~/ board.size ||
                j % board.size == cats.first % board.size)) {
          crosses.add(j);
        }
        if (step >= 2 && cats.any((cat) => board.excludes(j, cat))) {
          crosses.add(j);
        }
      }
      step++;
    });
  }

  Widget cell(int index, double side) {
    final active = index == target;
    final cat = cats.contains(index);
    return GestureDetector(
      key: active ? const ValueKey('lesson_target') : ValueKey('lesson_$index'),
      behavior: HitTestBehavior.opaque,
      onTap: () => move(index, false),
      onDoubleTap: () => move(index, true),
      onLongPress: () => move(index, true),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: active || cat || finished
              ? Colors.transparent
              : _night.withValues(alpha: .30),
          borderRadius: BorderRadius.circular(10),
          border: active ? Border.all(color: Colors.white, width: 3) : null,
          boxShadow: active
              ? [const BoxShadow(color: Color(0x90fffbb1), blurRadius: 12)]
              : null,
        ),
        alignment: Alignment.center,
        child: cat
            ? _blockCat(
                side,
                (size) => Reaction(
                  Beat.rescue,
                  seed: index,
                  child: Tabby(size: size, happy: finished),
                ),
              )
            : active
            ? Icon(Icons.touch_app_rounded, color: _night, size: side * .55)
            : crosses.contains(index)
            ? Icon(Icons.close_rounded, size: side * .58, color: _night)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _night,
    appBar: AppBar(
      backgroundColor: _night,
      foregroundColor: _aqua,
      title: Text(context.tr('Nasıl oynanır?', 'How to play')),
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math.min(
            box.maxWidth - 16,
            math.max(260.0, box.maxHeight - 250),
          );
          return SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: width,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: step / (board.size + 2),
                      color: _aqua,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Row(
                        children: [
                          Tabby(size: 54, happy: finished),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              instruction(context),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    VoxelTable(
                      width: width,
                      count: board.size,
                      regions: board.regions,
                      palette: _palette,
                      tilted: true,
                      tile: cell,
                      accent: _aqua,
                      onSwipe: null,
                    ),
                    const SizedBox(height: 18),
                    if (finished)
                      FilledButton.icon(
                        key: const ValueKey('lesson_done'),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.check_rounded),
                        label: Text(context.tr('Anladım', 'Got it')),
                      )
                    else
                      Text(
                        retry
                            ? marking
                                  ? context.tr(
                                      'Beyaz çerçeveye bir kez dokun.',
                                      'Tap the white outline once.',
                                    )
                                  : context.tr(
                                      'Beyaz çerçeveye çift dokun veya basılı tut.',
                                      'Double tap or hold the outlined tile.',
                                    )
                            : context.tr(
                                'Alıştırma • Can kaybetmezsin.',
                                'Practice • No hearts lost.',
                              ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _gold),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      context.tr(
                        'Kaydırarak bir sıra X koyabilirsin. Geri al son işaretlemeyi siler.',
                        'Swipe to mark a line of Xs. Undo reverses the last marking action.',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
