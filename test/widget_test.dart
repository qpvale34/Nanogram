import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/screens/showcase_screen.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  test('All built-in puzzles have valid 5x5 multi-ore solutions and clues', () {
    expect(kBuiltInPuzzles.length, 3);
    for (final NonogramPuzzle puzzle in kBuiltInPuzzles) {
      expect(puzzle.size, 5);
      expect(puzzle.solution.length, 5);
      for (final List<OreType?> row in puzzle.solution) {
        expect(row.length, 5);
      }

      final Map<OreType, int> counts = puzzle.requiredOreCounts;
      final int sumCounts = counts.values.fold<int>(0, (int a, int b) => a + b);
      expect(sumCounts, puzzle.totalTargetCells);
      expect(puzzle.rowClues.length, 5);
      expect(puzzle.colClues.length, 5);
    }
  });

  testWidgets('1st-person HUD, hotbar, TNT fail & retry flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const Nanogram3DApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('1/1 CAN • TEK HATA = BOMBA'), findsOneWidget);
    for (final String label in <String>[
      'Yakut',
      'Altın',
      'Zümrüt',
      'Elmas',
      'Obsid.',
      'İşaret',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    // Select Zümrüt (wrong ore for Yakut Kalp)
    await tester.tap(find.text('Zümrüt').first);
    await tester.pump();

    // Tap cell (2, 2) on VoxelCanvas3D
    final Finder canvasFinder = find.byType(VoxelCanvas3D);
    expect(canvasFinder, findsOneWidget);
    final VoxelCanvas3DState canvasState = tester.state<VoxelCanvas3DState>(
      canvasFinder,
    );
    final Offset? cellCenter = canvasState.getCellScreenCenter(2, 2);
    expect(cellCenter, isNotNull);
    final Offset topLeft = tester.getTopLeft(canvasFinder);
    await tester.tapAt(topLeft + cellCenter!);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));

    expect(find.text('PATLADI!'), findsOneWidget);
    expect(find.text('0/1 CAN • PATLADI!'), findsOneWidget);
    expect(find.text('Tekrar Dene'), findsOneWidget);

    await tester.tap(find.text('Tekrar Dene'));
    await tester.pump();

    expect(find.text('1/1 CAN • TEK HATA = BOMBA'), findsOneWidget);
    expect(find.text('PATLADI!'), findsNothing);
  });

  testWidgets('Quick solve opens solved dialog and navigates to Showcase', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const Nanogram3DApp());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('Hızlı Çöz'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Yakut Kalp Çözüldü!'), findsOneWidget);
    await tester.tap(find.text('3D Vitrinde Gör'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ShowcaseScreen), findsOneWidget);
  });
}
