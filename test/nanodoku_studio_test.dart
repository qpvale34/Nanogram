import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/board.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/award.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/score_card.dart'
    show scoreCardPng;
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  testWidgets('Studio board retains projected targets in both camera views', (
    tester,
  ) async {
    const soundChannel = MethodChannel('com.nanogram3d.app/game_audio');
    final sounds = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(soundChannel, (call) async {
      if (call.method == 'play') sounds.add(call.arguments['cue'] as String);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(soundChannel, null));
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'nanodoku_journal:progress:nanodoku_v1:': <String>['0', '0', '36'],
    });
    await tester.runAsync(() => TrophyBlocks.forOre(OreType.ruby));
    await tester.runAsync(() async {
      final root = Platform.environment['FLUTTER_ROOT'];
      final artifacts = root == null
          ? File(Platform.resolvedExecutable).parent.parent.parent
          : Directory('$root/bin/cache/artifacts');
      final fonts = Directory('${artifacts.path}/material_fonts');
      if (!await fonts.exists()) return;
      for (final file in fonts.listSync().whereType<File>()) {
        final name = file.uri.pathSegments.last.toLowerCase();
        final family = switch (name) {
          'roboto-regular.ttf' ||
          'roboto-bold.ttf' ||
          'roboto-black.ttf' => 'Roboto',
          'materialicons-regular.otf' => 'MaterialIcons',
          _ => null,
        };
        if (family != null) {
          await ui.loadFontFromList(
            await file.readAsBytes(),
            fontFamily: family,
          );
        }
      }
    });
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/nanodoku/surfaces.png'),
        context,
      );
      await precacheImage(
        const AssetImage('assets/nanodoku/stage_0.png'),
        context,
      );
      await precacheImage(
        const AssetImage('assets/nanodoku/endless_kittens.png'),
        context,
      );
      await precacheImage(
        const AssetImage('assets/nanodoku/kittens.png'),
        context,
      );
    });

    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: key, child: const Nanogram3DApp.nanodoku()),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      if (Platform.environment['GITHUB_ACTIONS'] != 'true') return;
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final frame = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
        frame.dispose();
        final file = File('build/nanodoku-samples/$name.png');
        await file.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
      });
    }

    void expectTopShortcuts(String belowKey) {
      final belowTop = tester.getRect(find.byKey(ValueKey(belowKey))).top;
      final rects = <Rect>[];
      for (final id in const [
        'nano_collection',
        'nano_records',
        'nano_premium',
      ]) {
        final finder = find.byKey(ValueKey(id));
        expect(finder, findsOneWidget);
        final button = tester.widget<IconButton>(finder);
        expect(button.tooltip, isNotEmpty);
        expect(
          find.descendant(of: finder, matching: find.byType(Text)),
          findsNothing,
        );
        final rect = tester.getRect(finder);
        expect(rect.width, rect.height);
        expect(rect.width, greaterThanOrEqualTo(48));
        expect(rect.bottom, lessThanOrEqualTo(belowTop));
        rects.add(rect);
      }
      for (final rect in rects.skip(1)) {
        expect(rect.top, rects.first.top);
        expect(rect.size, rects.first.size);
      }
    }

    await capture('lobby');
    expectTopShortcuts('nano_enter');
    Future<void> tapKey(String id) async {
      final target = find.byKey(ValueKey(id));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tapKey('nano_settings');
    await capture('settings');
    expect(find.byKey(const ValueKey('nano_options_style')), findsNothing);
    await tapKey('nano_share_game');
    expect(find.byKey(const ValueKey('nano_send_link')), findsOneWidget);
    expect(find.byKey(const ValueKey('nano_send_apk')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapKey('nano_tutorial');
    await capture('lesson');
    await back();
    await back();
    await tapKey('nano_enter');
    await capture('new-player');
    await tester.enterText(find.byKey(const ValueKey('nano_name')), 'Deniz');
    await tapKey('nano_confirm_name');
    expect(find.textContaining('Deniz'), findsOneWidget);
    await capture('islands');
    expectTopShortcuts('nano_league');
    await tapKey('nano_records');
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    await back();
    await tapKey('nano_premium');
    expect(find.byKey(const ValueKey('shop_filter_all')), findsOneWidget);
    await back();
    await tapKey('nano_pet');
    await tapKey('island_route_1');
    expect(find.byKey(const ValueKey('nano_level_7')), findsOneWidget);
    await tapKey('island_route_0');
    await tapKey('nano_league');
    await tapKey('league_add');
    await tester.enterText(find.byKey(const ValueKey('league_name')), 'Mavi');
    await tapKey('league_start');
    expect(find.textContaining('Mavi'), findsOneWidget);
    await tapKey('nano_league');
    await capture('standings');
    await tapKey('league_player_');
    await tapKey('nano_home');
    await tapKey('nano_premium');
    await capture('shop');
    await tapKey('nano_mask_1');
    await capture('checkout');
    await tapKey('shop_test_buy');
    await tapKey('nano_mask_1');
    expect(find.byKey(const ValueKey('shop_test_buy')), findsNothing);
    await tapKey('shop_reset_tests');
    await tester.ensureVisible(find.byKey(const ValueKey('nano_premium_code')));
    await tester.enterText(
      find.byKey(const ValueKey('nano_premium_code')),
      '123456',
    );
    await tapKey('nano_premium_activate');
    await tapKey('nano_theme_2');
    await capture('premium');
    await tapKey('nano_mask_7');
    await capture('orchid');
    await tapKey('nano_mask_2');
    await capture('masks');
    await tapKey('nano_skin_2');
    await capture('skins');
    await back();
    await tapKey('nano_collection');
    await tapKey('nano_listen');
    expect(sounds.last, 'nano_voice_0');
    await tapKey('nano_pick_0');
    await tapKey('nano_earring_3');
    await tapKey('nano_charm_1');
    await capture('jewelry');
    await tapKey('nano_listen');
    await capture('fitted');
    await tapKey('nano_wing_2');
    await capture('wings');
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, 1550),
    );
    await tester.pumpAndSettle();
    await capture('collection');
    await back();
    await capture('customized');
    await tapKey('nano_settings');
    await capture('profile');
    await tapKey('nano_edit_player');
    await tester.enterText(
      find.byKey(const ValueKey('nano_rename_name')),
      'Ada',
    );
    await tapKey('nano_rename_save');
    expect(find.text('Ada'), findsOneWidget);
    await tapKey('nano_show_name');
    await back();
    expect(find.text('Ada'), findsOneWidget);
    await tapKey('nano_records');
    await capture('records');
    await back();
    await tapKey('nano_enter');
    await tapKey('nano_play');
    final cell = find.byKey(const ValueKey('nano_cell_24'));
    final y = tester.getCenter(cell).dy;
    expect(find.byType(VoxelTable), findsOneWidget);
    expect(tester.widget<VoxelTable>(find.byType(VoxelTable)).skin, 2);
    await tester.longPress(find.byKey(const ValueKey('nano_cell_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nano_cat_0')), findsOneWidget);
    expect(sounds, contains('nano_place_0'));
    final start = tester.getCenter(find.byKey(const ValueKey('nano_cell_1')));
    final end = tester.getCenter(find.byKey(const ValueKey('nano_cell_4')));
    await tester.dragFrom(start, end - start);
    await tester.pumpAndSettle();
    for (int i = 1; i < 5; i++) {
      expect(find.byKey(ValueKey('nano_mark_$i')), findsOneWidget);
    }
    await capture('studio');
    await tapKey('nano_records');
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    await back();
    await tapKey('nano_collection');
    expect(find.byKey(const ValueKey('nano_pick_11')), findsOneWidget);
    await tapKey('nano_pick_11');
    expect(sounds.last, 'nano_voice_11');
    await capture('new-cats');
    await back();
    expect(find.byKey(const ValueKey('nano_cat_0')), findsOneWidget);
    await capture('sakura');
    await tapKey('nano_share_score');
    expect(find.byType(AwardCard), findsOneWidget);
    await back();
    await tapKey('nano_premium');
    await tapKey('shop_filter_earring');
    await capture('earrings');
    await back();
    expect(find.byKey(const ValueKey('nano_cat_0')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('nano_undo')));
    await tester.tap(find.byKey(const ValueKey('nano_undo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nano_mark_1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('nano_view')));
    await tester.pumpAndSettle();
    expect(tester.getCenter(cell).dy, greaterThan(y));
    await tester.tap(cell);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nano_mark_24')), findsOneWidget);
    await capture('overhead');
    await tapKey('game_settings');
    await tapKey('nano_region_numbers');
    await back();
    expect(find.byKey(const ValueKey('nano_mark_24')), findsOneWidget);
    expect(find.byKey(const ValueKey('nano_region_badge_24')), findsOneWidget);
    await capture('regions');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    SharedPreferences.setMockInitialValues({
      'last_player': 'Mavi',
      'nanodoku_v1:Mavi': <String>['49'],
      for (int i = 1; i <= 48; i++)
        'nanodoku_stars:nanodoku_v1:Mavi:$i': i % 4 == 0 ? 2 : 3,
    });
    await tester.pumpWidget(
      RepaintBoundary(key: key, child: const Nanogram3DApp.nanodoku()),
    );
    await tester.pumpAndSettle();
    await tapKey('nano_enter');
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/nanodoku/paw_cup.png'),
        tester.element(find.byKey(const ValueKey('nano_trophy'))),
      );
    });
    for (final entry in ['nano_share_score', 'nano_trophy']) {
      await tapKey(entry);
      await capture(entry);
      final frame = tester.renderObject<RenderRepaintBoundary>(
        find
            .ancestor(
              of: find.byType(AwardCard),
              matching: find.byType(RepaintBoundary),
            )
            .first,
      );
      await tester.runAsync(() async {
        final bytes = await scoreCardPng(frame);
        expect(bytes.getUint32(0), 0x89504e47);
        expect(bytes.getUint32(16), greaterThan(900));
      });
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('nano_clear_score')), findsNothing);
    await tapKey('nano_settings');
    await tapKey('nano_share_score');
    expect(find.byType(AwardCard), findsOneWidget);
    await back();
    await tapKey('nano_delete_player');
    await capture('delete-profile');
    await tapKey('nano_cancel_delete');
    await back();
    expect(find.textContaining('13200'), findsOneWidget);
    expect(find.byKey(const ValueKey('nano_trophy')), findsOneWidget);
    expect(find.byKey(const ValueKey('nano_level_48')), findsOneWidget);
    await capture('endless-map');
    await tapKey('nano_play');
    expect(find.byKey(const ValueKey('nano_board_49')), findsOneWidget);
    expect(find.byIcon(Icons.auto_fix_high_rounded), findsNothing);
    expect(find.byIcon(Icons.lightbulb_outline_rounded), findsNothing);
    await capture('endless');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    final firstIsland = NanodokuBoard.forLevel(6);
    SharedPreferences.setMockInitialValues({
      'last_player': 'Mavi',
      'nanodoku_v1:Mavi': <String>[
        '6',
        for (int r = 1; r < firstIsland.size; r++)
          'c${r * firstIsland.size + firstIsland.columns[r]}',
      ],
    });
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: const Nanogram3DApp.nanodoku(
          showAds: true,
          banner: SizedBox(height: 50),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapKey('nano_enter');
    await tapKey('nano_play');
    await tester.longPress(
      find.byKey(ValueKey('nano_cell_${firstIsland.columns.first}')),
    );
    await tester.pumpAndSettle();
    await tapKey('nano_next');
    await capture('support');
    await tapKey('nano_support_premium');
    await capture('ad-free');
  });
}
