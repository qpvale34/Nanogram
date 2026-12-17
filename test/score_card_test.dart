import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/screens/player_screen.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/score_card.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_store.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/hex_cup.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/services/score_trash.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const font = String.fromEnvironment('SCORE_FONT');
  if (font.isNotEmpty) {
    setUpAll(() async {
      final loader = FontLoader('Roboto')
        ..addFont(
          File(font).readAsBytes().then((data) => ByteData.sublistView(data)),
        );
      await loader.load();
    });
  }
  test(
    'Loading a finished Hekzagram save cannot reinstate a purged record',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = FreeStore('ADA');
      final model = blueprints.first;
      await store.save(model, model.cells.keys.toSet());
      await ScoreTrash.move('hex_record:ADA:${model.id}');
      await ScoreTrash.purge((await ScoreTrash.list()).single);
      final run = (await store.loadRuns([model]))[model.id]!;
      expect(run.best, isNull);
      expect(run.won, isTrue);
      expect(run.placed.length, model.cells.length);
      await store.save(model, {}, seconds: 0);
      await store.save(model, model.cells.keys.toSet());
      expect((await store.loadRuns([model]))[model.id]!.best, isNotNull);
    },
  );

  for (final hex in [false, true]) {
    testWidgets('Score PNG contains only selected record, hex=$hex', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({
        'record:ADA:heart': 1250,
        'hex_record:ECE:house': 2600,
      });
      await tester.pumpWidget(const MaterialApp(home: LeaderboardScreen()));
      await tester.pumpAndSettle();
      if (hex) {
        await tester.tap(find.text('Hekzagram 3D'));
        await tester.pumpAndSettle();
      }
      final context = tester.element(find.byType(LeaderboardScreen));
      await tester.runAsync(() async {
        if (hex) {
          await FreeMesh.load(blueprints.first);
        } else {
          await GlbLoader.fromAsset('assets/models/heart_trophy.glb');
        }
        await precacheImage(const AssetImage('docs/play/icon.png'), context);
      });
      await tester.tap(
        find.byKey(
          ValueKey(
            hex ? 'share_hex_record:ECE:house' : 'share_record:ADA:heart',
          ),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('score_card'));
      expect(card, findsOneWidget);
      expect(find.byType(Glb3DViewer), findsOneWidget);
      expect(find.text(hex ? 'ECE' : 'ADA'), findsOneWidget);
      expect(find.text(hex ? '2600' : '1250'), findsOneWidget);
      expect(find.text(hex ? 'ADA' : 'ECE'), findsNothing);
      expect(find.text('Beni geçebilir misin?'), findsOneWidget);
      await _verifyPng(tester, card, '$hex');
    });

    testWidgets('Gold cup PNG for both games, hex=$hex', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      final context = tester.element(find.byType(ScaffoldMessenger));
      await tester.runAsync(() async {
        await FreeMesh.load(hexCup);
        await precacheImage(const AssetImage('docs/play/icon.png'), context);
      });
      await tester.pumpWidget(
        MaterialApp(
          home: ScorePreview.cup(player: 'DENİZ', hex: hex, score: 24986),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('score_card'));
      expect(card, findsOneWidget);
      expect(find.byType(Glb3DViewer), findsOneWidget);
      for (final text in [
        'DENİZ',
        '24986',
        'Kupayı kazandım!',
        'Tüm bölümleri geçtim!',
        'Yaşasın!',
      ]) {
        expect(
          find.descendant(of: card, matching: find.text(text)),
          findsOneWidget,
        );
      }
      expect(
        find.textContaining(hex ? 'Hekzagram 3D' : 'Nanogram 3D'),
        findsOneWidget,
      );
      expect(find.text('Beni geçebilir misin?'), findsNothing);
      await _verifyPng(tester, card, 'cup-$hex');
    });
  }
}

Future<void> _verifyPng(WidgetTester tester, Finder card, String id) async {
  final render = tester.renderObject<RenderRepaintBoundary>(
    find.ancestor(of: card, matching: find.byType(RepaintBoundary)).first,
  );
  await tester.runAsync(() async {
    final bytes = await scoreCardPng(render);
    expect(bytes.getUint32(0), 0x89504e47);
    expect(bytes.getUint32(16), 1080);
    expect(bytes.getUint32(20), 1350);
    if (const bool.fromEnvironment('CAPTURE_SCORE')) {
      await File('score-$id.png').writeAsBytes(bytes.buffer.asUint8List());
    }
  });
  expect(tester.takeException(), isNull);
}
