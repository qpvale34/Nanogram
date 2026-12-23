import 'package:flutter/material.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_screen.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_model.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/screens/puzzle_screen.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Rotate both final boards and their full 3D samples', (
    tester,
  ) async {
    final puzzle = kBuiltInPuzzles.last;
    final model = blueprints.last;
    final sample = await tester.runAsync(
      () => GlbLoader.fromAsset(puzzle.glbAssetPath),
    );
    final sculpture = await tester.runAsync(() => FreeMesh.load(model));
    await tester.runAsync(
      () => Future.wait([
        for (final ore in nanogramOres)
          TrophyBlocks.forOre(ore, puzzleId: puzzle.id),
      ]),
    );
    Future<void> turn(Widget board) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: board)));
      await tester.pump();
      if (board is VoxelCanvas3D) {
        await tester.tap(find.byKey(const ValueKey('rotation_toggle')));
      }
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    }

    await turn(
      VoxelCanvas3D(
        puzzle: puzzle,
        placed: [for (final layer in puzzle.layers) layer.single],
        pendingCell: null,
        pendingOre: null,
        placementProgress: 1,
        completed: false,
        explosion: null,
        onPlatformCellTap: (_, _) {},
      ),
    );
    await turn(
      FreeView(
        model: model,
        placed: model.cells.keys.toSet(),
        tool: null,
        onCell: (_) {},
        rotating: true,
      ),
    );
    for (final mesh in [sample!, sculpture!.full]) {
      await turn(
        Glb3DViewer.fromMesh(
          key: ObjectKey(mesh),
          mesh: mesh,
          autoRotate: true,
        ),
      );
      final viewer = tester.state<Glb3DViewerState>(find.byType(Glb3DViewer));
      expect(viewer.orientation.$1, greaterThan(.65));
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Workbench popup and swipe switch keep tap placement available', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settings = GameSettingsController();
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      GameSettingsScope(
        controller: settings,
        child: MaterialApp(
          home: Scaffold(body: PuzzleScreen(puzzle: kBuiltInPuzzles.first)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final thumb = find.byKey(const ValueKey('trophy_preview_hold'));
    expect(tester.getSize(thumb), const Size(80, 68));
    expect(
      tester.getSize(find.byKey(const ValueKey('workbench'))).height,
      lessThan(145),
    );
    final ore = find.byKey(const ValueKey('ore_tray_ruby'));
    expect(find.descendant(of: ore, matching: find.byType(Text)), findsNothing);
    await tester.longPress(ore);
    await tester.pumpAndSettle();
    expect(find.text(OreType.ruby.label, findRichText: true), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    final menu = find.byKey(const ValueKey('bench_tools'));
    expect(
      find.descendant(of: menu, matching: find.byIcon(Icons.more_vert)),
      findsOneWidget,
    );
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bench_dialog')), findsOneWidget);
    expect(find.text('Aşamalar ve kayıtlar'), findsOneWidget);
    expect(find.text('Sıfırdan başla'), findsOneWidget);
    expect(find.text('Hızlı Çöz'), findsOneWidget);
    await tester.tap(find.text('Model kendi etrafında dönsün'));
    await tester.pumpAndSettle();
    expect(settings.value.autoRotatePreview, isFalse);
    await tester.tapAt(const Offset(8, 50));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bench_dialog')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
    await tester.pump();
    final toggle = find.byKey(const ValueKey('swipe_fill_toggle'));
    final board = find.byType(VoxelCanvas3D);
    VoxelCanvas3D read() => tester.widget<VoxelCanvas3D>(board);
    Offset point(int x) =>
        tester.getTopLeft(board) +
        tester
            .state<VoxelCanvas3DState>(board)
            .getPlatformCellScreenCenter(2, x)!;
    expect(read().onStroke, isNotNull);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(read().onStroke, isNull);
    final saved = GameSettingsController();
    await saved.load();
    expect(saved.value.swipeFill, isFalse);
    expect(saved.value.autoRotatePreview, isFalse);
    saved.dispose();
    final from = point(1);
    final finger = await tester.startGesture(from);
    await finger.moveBy(const Offset(21, 0));
    await finger.moveBy(const Offset(12, 0));
    await finger.up();
    await tester.pumpAndSettle();
    expect(read().placed[2].whereType<OreType>(), isEmpty);
    await tester.tapAt(point(2));
    await tester.pumpAndSettle();
    expect(read().placed[2][2], OreType.ruby);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(read().onStroke, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final shaded in [false, true]) {
    testWidgets('Fast swipe crosses all 19 slots in order (shaded: $shaded)', (
      tester,
    ) async {
      final puzzle = kBuiltInPuzzles.last;
      final hits = <(int, int)>[];
      final controller = GameSettingsController()
        ..value = GameSettings(hexSlots: shaded);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        GameSettingsScope(
          controller: controller,
          child: MaterialApp(
            home: Scaffold(
              body: VoxelCanvas3D(
                puzzle: puzzle,
                placed: List.generate(
                  puzzle.height,
                  (_) => List.filled(puzzle.size, null),
                ),
                pendingCell: null,
                pendingOre: null,
                placementProgress: 0,
                completed: false,
                explosion: null,
                onPlatformCellTap: (_, _) => fail('unexpected tap'),
                onStroke: hits.addAll,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final board = find.byType(VoxelCanvas3D);
      final state = tester.state<VoxelCanvas3DState>(board);
      Offset point(int x) =>
          tester.getTopLeft(board) + state.getPlatformCellScreenCenter(9, x)!;
      final swipe = await tester.startGesture(point(0));
      await swipe.moveTo(point(18));
      await swipe.up();
      expect(hits, List.generate(19, (x) => (9, x)));
    });
  }

  testWidgets(
    'Shaded slots stay aligned after switching, placing and rotating',
    (tester) async {
      final puzzle = kBuiltInPuzzles.last;
      await tester.runAsync(() => GlbLoader.fromAsset(puzzle.glbAssetPath));
      final settings = GameSettingsController();
      addTearDown(settings.dispose);
      final board = find.byType(VoxelCanvas3D);
      final placed = [
        for (final level in puzzle.layers) List<OreType?>.of(level.single),
      ];
      for (final row in placed) {
        for (var c = 0; c < row.length; c += 2) {
          row[c] = null;
        }
      }
      final taps = <(int, int)>[];
      await tester.pumpWidget(
        GameSettingsScope(
          controller: settings,
          child: MaterialApp(
            home: Scaffold(
              body: VoxelCanvas3D(
                puzzle: puzzle,
                placed: placed,
                pendingCell: null,
                pendingOre: null,
                placementProgress: 1,
                completed: false,
                explosion: null,
                onPlatformCellTap: (r, c) => taps.add((r, c)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final state = tester.state<VoxelCanvas3DState>(board);
      Offset at(int r, int c) =>
          tester.getTopLeft(board) + state.getPlatformCellScreenCenter(r, c)!;
      final old = at(9, 2);
      settings.value = const GameSettings(hexSlots: true);
      await tester.pump();
      expect(at(9, 2), old);
      await tester.tapAt(at(9, 2));
      await tester.drag(board, const Offset(55, 0));
      await tester.pump();
      await tester.tapAt(at(8, 14));
      expect(taps, [(9, 2), (8, 14)]);
      settings.value = const GameSettings();
      await tester.pump();
      await tester.tapAt(at(10, 6));
      expect(taps.last, (10, 6));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Manual selection, fast fill, retracing and first error', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PuzzleScreen(puzzle: kBuiltInPuzzles.first)),
      ),
    );
    await tester.pumpAndSettle();
    final board = find.byType(VoxelCanvas3D);
    VoxelCanvas3D read() => tester.widget<VoxelCanvas3D>(board);
    Offset point(int row, int col) =>
        tester.getTopLeft(board) +
        tester
            .state<VoxelCanvas3DState>(board)
            .getPlatformCellScreenCenter(row, col)!;
    await tester.tapAt(point(2, 0));
    await tester.pumpAndSettle();
    expect(read().placed[2][0], isNull);
    await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
    await tester.pump();
    final first = point(2, 0);
    final swipe = await tester.startGesture(first);
    await swipe.moveTo(point(2, 4));
    await tester.pump();
    await swipe.moveTo(first);
    await swipe.up();
    await tester.pump();
    expect(read().placed[2], List.filled(5, OreType.ruby));
    expect(point(2, 0), first);
    final wrong = await tester.startGesture(point(1, 2));
    await wrong.moveTo(point(1, 4));
    await wrong.up();
    await tester.pump();
    expect(read().placed[1][3], OreType.ruby);
    expect(read().pendingCell, (1, 4));
    await tester.pump(const Duration(milliseconds: 400));
    expect(read().explosion, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final wire in [false, true]) {
    testWidgets('Hekzagram skips full slots during a swipe (wire: $wire)', (
      tester,
    ) async {
      const piece = (OreType.ruby, BlockShape.cube, 0);
      final model = Blueprint('sweep', 'Sweep', {
        for (var x = -2; x <= 2; x++) (x, 0, 0): piece,
      });
      await tester.runAsync(() => FreeMesh.load(model));
      final hits = <Cell>[];
      await tester.pumpWidget(
        GameSettingsScope(
          controller: GameSettingsController()
            ..value = GameSettings(hexBoardWire: wire),
          child: MaterialApp(
            home: Scaffold(
              body: FreeView(
                model: model,
                placed: const {(0, 0, 0)},
                tool: piece.tool,
                onCell: (_) => fail('unexpected tap'),
                onStroke: hits.addAll,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final board = find.byType(FreeView);
      final view = FreeProjection(model, tester.getSize(board), .52, .36);
      Offset cell(int x) => tester.getTopLeft(board) + view.centerOf((x, 0, 0));
      final swipe = await tester.startGesture(cell(-2));
      await swipe.moveTo(cell(2));
      await swipe.moveTo(cell(-2));
      await swipe.up();
      expect(hits, [(-2, 0, 0), (-1, 0, 0), (1, 0, 0), (2, 0, 0)]);
    });
  }
  testWidgets('Single-finger horizontal drag rotates both boards yaw', (
    tester,
  ) async {
    final puzzle = kBuiltInPuzzles.last;
    await tester.runAsync(() => GlbLoader.fromAsset(puzzle.glbAssetPath));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VoxelCanvas3D(
            puzzle: puzzle,
            placed: List.generate(
              puzzle.height,
              (_) => List<OreType?>.filled(puzzle.size, null),
            ),
            pendingCell: null,
            pendingOre: null,
            placementProgress: 1,
            completed: false,
            explosion: null,
            onPlatformCellTap: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final voxelBoard = find.byType(VoxelCanvas3D);
    final voxelState = tester.state<VoxelCanvas3DState>(voxelBoard);
    final voxelInitialYaw = voxelState.cameraYaw;
    await tester.drag(voxelBoard, const Offset(80, 0));
    await tester.pump();
    final voxelAfterRight = voxelState.cameraYaw;
    expect(voxelAfterRight, lessThan(voxelInitialYaw));
    await tester.drag(voxelBoard, const Offset(-160, 0));
    await tester.pump();
    expect(voxelState.cameraYaw, greaterThan(voxelAfterRight));

    final model = blueprints.last;
    await tester.runAsync(() => FreeMesh.load(model));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FreeView(
            model: model,
            placed: const <Cell>{},
            tool: null,
            onCell: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final freeBoard = find.byType(FreeView);
    final freeState = tester.state<FreeViewState>(freeBoard);
    final freeInitialYaw = freeState.cameraYaw;
    await tester.drag(freeBoard, const Offset(80, 0));
    await tester.pump();
    final freeAfterRight = freeState.cameraYaw;
    expect(freeAfterRight, lessThan(freeInitialYaw));
    await tester.drag(freeBoard, const Offset(-160, 0));
    await tester.pump();
    expect(freeState.cameraYaw, greaterThan(freeAfterRight));
  });

  testWidgets(
    'Nanogram bench_tools reset_view resets cameraYaw and cameraPitch without losing data',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final puzzle = kBuiltInPuzzles.first;
      await tester.runAsync(() => GlbLoader.fromAsset(puzzle.glbAssetPath));
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: PuzzleScreen(puzzle: puzzle))),
      );
      await tester.pumpAndSettle();

      final board = find.byType(VoxelCanvas3D);
      final state = tester.state<VoxelCanvas3DState>(board);
      await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
      await tester.pump();
      await tester.tapAt(
        tester.getTopLeft(board) + state.getPlatformCellScreenCenter(2, 0)!,
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(
        tester.widget<VoxelCanvas3D>(board).placed[2][0],
        isNotNull,
      );

      await tester.dragFrom(tester.getTopLeft(board) + state.getPlatformCellScreenCenter(2, 0)!, const Offset(-100, 0));
      await tester.pump();
      expect(state.cameraYaw, greaterThan(.6));

      await tester.tap(find.byKey(const ValueKey('rotation_toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const ValueKey('bench_tools')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Bakış açısını sıfırla'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reset_view')));
      await tester.pump();

      expect(state.cameraYaw, 0);
      expect(state.cameraPitch, .22);

      await tester.pump(const Duration(milliseconds: 200));
      expect(state.cameraYaw, 0);
      expect(state.cameraPitch, .22);
      expect(
        tester.widget<VoxelCanvas3D>(board).placed[2][0],
        isNotNull,
      );
    },
  );

  testWidgets(
    'Hex bench_tools reset_view resets cameraYaw and cameraPitch without losing data',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() => FreeMesh.load(blueprints.first));
      await tester.pumpWidget(
        const MaterialApp(home: FreeScreen(player: 'TestPlayer')),
      );
      await tester.pumpAndSettle();

      final board = find.byType(FreeView);
      final state = tester.state<FreeViewState>(board);
      await tester.drag(board, const Offset(-80, 0));
      await tester.pump();
      expect(state.cameraYaw, greaterThan(.6));

      await tester.tap(find.byKey(const ValueKey('rotation_toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const ValueKey('bench_tools')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Bakış açısını sıfırla'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reset_view')));
      await tester.pump();

      expect(state.cameraYaw, 0);
      expect(state.cameraPitch, .22);

      await tester.pump(const Duration(milliseconds: 200));
      expect(state.cameraYaw, 0);
      expect(state.cameraPitch, .22);
      expect(
        tester.widget<FreeView>(board).model.id,
        blueprints.first.id,
      );
    },
  );
}
