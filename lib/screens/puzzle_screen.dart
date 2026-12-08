import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';

class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({
    super.key,
    required this.puzzles,
    required this.solvedIds,
    required this.onPuzzleSolved,
    required this.onOpenShowcase,
  });

  final List<NonogramPuzzle> puzzles;
  final Set<String> solvedIds;
  final void Function(String puzzleId) onPuzzleSolved;
  final void Function(NonogramPuzzle puzzle) onOpenShowcase;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen> {
  int _selectedIndex = 0;
  bool _markXMode = false;
  late List<List<CellState>> _grid;

  NonogramPuzzle get _puzzle => widget.puzzles[_selectedIndex];

  @override
  void initState() {
    super.initState();
    _resetGrid();
  }

  void _resetGrid() {
    final int n = _puzzle.size;
    _grid = List<List<CellState>>.generate(
      n,
      (_) => List<CellState>.filled(n, CellState.empty),
    );
  }

  void _selectPuzzle(int index) {
    setState(() {
      _selectedIndex = index;
      _resetGrid();
    });
  }

  void _toggleCell(int r, int c) {
    setState(() {
      final CellState current = _grid[r][c];
      if (_markXMode) {
        _grid[r][c] = current == CellState.markedX
            ? CellState.empty
            : CellState.markedX;
      } else {
        _grid[r][c] = current == CellState.filled
            ? CellState.empty
            : CellState.filled;
      }
    });
    _checkSolved();
  }

  void _autoSolve() {
    setState(() {
      for (int r = 0; r < _puzzle.size; r++) {
        for (int c = 0; c < _puzzle.size; c++) {
          _grid[r][c] = _puzzle.solution[r][c] == 1
              ? CellState.filled
              : CellState.empty;
        }
      }
    });
    _checkSolved();
  }

  void _checkSolved() {
    bool allMatch = true;
    for (int r = 0; r < _puzzle.size; r++) {
      for (int c = 0; c < _puzzle.size; c++) {
        final bool shouldFill = _puzzle.solution[r][c] == 1;
        final bool isFilled = _grid[r][c] == CellState.filled;
        if (shouldFill != isFilled) {
          allMatch = false;
          break;
        }
      }
      if (!allMatch) break;
    }

    if (allMatch) {
      widget.onPuzzleSolved(_puzzle.id);
      _showSolvedDialog();
    }
  }

  void _showSolvedDialog() {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: const Color(0xFF171A24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _puzzle.accentColor.withValues(alpha: 0.5)),
        ),
        title: Row(
          children: <Widget>[
            Icon(Icons.emoji_events_rounded, color: _puzzle.accentColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${_puzzle.title} Çözüldü!',
                style: const TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ],
        ),
        content: Text(
          '${_puzzle.gemLabel} kilidi açıldı. 3D Vitrin sekmesinde modeli döndürüp yakından inceleyebilirsin.',
          style: const TextStyle(color: Color(0xFFB0B7C8), fontSize: 14),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Kapat'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _puzzle.accentColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.onOpenShowcase(_puzzle);
            },
            icon: const Icon(Icons.view_in_ar_rounded, size: 18),
            label: const Text('3D Vitrinde Gör'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<List<int>> rowClues = _puzzle.rowClues;
    final List<List<int>> colClues = _puzzle.colClues;
    final bool isSolved = widget.solvedIds.contains(_puzzle.id);

    int filledCount = 0;
    for (final List<CellState> row in _grid) {
      for (final CellState cell in row) {
        if (cell == CellState.filled) filledCount++;
      }
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.puzzles.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (BuildContext context, int i) {
                  final NonogramPuzzle p = widget.puzzles[i];
                  final bool selected = i == _selectedIndex;
                  final bool solved = widget.solvedIds.contains(p.id);
                  return ChoiceChip(
                    selected: selected,
                    onSelected: (_) => _selectPuzzle(i),
                    avatar: Icon(
                      solved
                          ? Icons.check_circle_rounded
                          : Icons.grid_on_rounded,
                      size: 16,
                      color: solved
                          ? const Color(0xFF17BF63)
                          : (selected ? Colors.white : p.accentColor),
                    ),
                    label: Text(p.title),
                    selectedColor: p.accentColor.withValues(alpha: 0.25),
                    backgroundColor: const Color(0xFF171A24),
                    side: BorderSide(
                      color: selected
                          ? p.accentColor
                          : Colors.white.withValues(alpha: 0.1),
                    ),
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : const Color(0xFFB0B7C8),
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF171A24),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _puzzle.accentColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isSolved
                          ? Icons.emoji_events_rounded
                          : Icons.extension_rounded,
                      color: _puzzle.accentColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _puzzle.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_puzzle.subtitle} • $filledCount/${_puzzle.totalTargetCells} kare',
                          style: const TextStyle(
                            color: Color(0xFF9AA3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSolved)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF17BF63).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Açıldı',
                        style: TextStyle(
                          color: Color(0xFF17BF63),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF141720),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        const SizedBox(width: 58, height: 48),
                        ...List<Widget>.generate(_puzzle.size, (int c) {
                          final List<CellState> colCells =
                              List<CellState>.generate(
                                _puzzle.size,
                                (int r) => _grid[r][c],
                              );
                          final List<int> targetCol = List<int>.generate(
                            _puzzle.size,
                            (int r) => _puzzle.solution[r][c],
                          );
                          final bool sat = NonogramPuzzle.isLineSatisfied(
                            targetCol,
                            colCells,
                          );
                          return Container(
                            width: 48,
                            height: 48,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            alignment: Alignment.bottomCenter,
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              colClues[c].join('\n'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                                color: sat
                                    ? const Color(0xFF17BF63)
                                    : const Color(0xFFD0D6E4),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                    ...List<Widget>.generate(_puzzle.size, (int r) {
                      final bool sat = NonogramPuzzle.isLineSatisfied(
                        _puzzle.solution[r],
                        _grid[r],
                      );
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 58,
                            height: 48,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 8),
                            child: Text(
                              rowClues[r].join(' '),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: sat
                                    ? const Color(0xFF17BF63)
                                    : const Color(0xFFD0D6E4),
                              ),
                            ),
                          ),
                          ...List<Widget>.generate(_puzzle.size, (int c) {
                            final CellState state = _grid[r][c];
                            return GestureDetector(
                              onTap: () => _toggleCell(r, c),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                width: 48,
                                height: 48,
                                margin: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: state == CellState.filled
                                      ? _puzzle.accentColor
                                      : const Color(0xFF1E2230),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: state == CellState.filled
                                        ? _puzzle.accentColor.withValues(
                                            alpha: 0.9,
                                          )
                                        : Colors.white.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: state == CellState.markedX
                                    ? const Icon(
                                        Icons.close_rounded,
                                        color: Color(0xFF7B8499),
                                        size: 20,
                                      )
                                    : null,
                              ),
                            );
                          }),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: const <ButtonSegment<bool>>[
                      ButtonSegment<bool>(
                        value: false,
                        icon: Icon(Icons.square_rounded, size: 16),
                        label: Text('Doldur'),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: Icon(Icons.close_rounded, size: 16),
                        label: Text('X İşareti'),
                      ),
                    ],
                    selected: <bool>{_markXMode},
                    onSelectionChanged: (Set<bool> val) {
                      setState(() {
                        _markXMode = val.first;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(_resetGrid);
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Sıfırla'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _autoSolve,
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                    label: const Text('Hızlı Çöz'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
