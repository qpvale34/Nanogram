import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import 'puzzle_screen.dart';
import 'showcase_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  final Set<String> _solvedIds = <String>{};
  String? _showcasePuzzleId;

  void _onPuzzleSolved(String puzzleId) {
    setState(() {
      _solvedIds.add(puzzleId);
    });
  }

  void _openShowcase(NonogramPuzzle puzzle) {
    setState(() {
      _showcasePuzzleId = puzzle.id;
      _tabIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: <Widget>[
            Icon(Icons.diamond_rounded, color: Color(0xFFD4AF37), size: 22),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Nanogram 3D',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF171A24),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Text(
                  'Stage 1 · ${_solvedIds.length}/${kBuiltInPuzzles.length} Kupa',
                  style: const TextStyle(
                    color: Color(0xFFD4AF37),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: <Widget>[
          PuzzleScreen(
            puzzles: kBuiltInPuzzles,
            solvedIds: _solvedIds,
            onPuzzleSolved: _onPuzzleSolved,
            onOpenShowcase: _openShowcase,
          ),
          ShowcaseScreen(
            puzzles: kBuiltInPuzzles,
            solvedIds: _solvedIds,
            initialPuzzleId: _showcasePuzzleId,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        height: 54,
        selectedIndex: _tabIndex,
        onDestinationSelected: (int idx) {
          setState(() {
            _tabIndex = idx;
          });
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.grid_on_rounded),
            selectedIcon: Icon(Icons.grid_on_rounded, color: Color(0xFFD4AF37)),
            label: 'Bulmaca',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_in_ar_rounded),
            selectedIcon: Icon(
              Icons.view_in_ar_rounded,
              color: Color(0xFFD4AF37),
            ),
            label: '3D Vitrin',
          ),
        ],
      ),
    );
  }
}
