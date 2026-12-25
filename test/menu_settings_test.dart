import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';

import 'still_menu.dart';

import 'package:reklam_getirisi_uygulamasi/edition.dart';

import 'package:reklam_getirisi_uygulamasi/widgets/neon_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';
import 'package:reklam_getirisi_uygulamasi/services/premium_pass.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/screens/menu_screen.dart';
import 'package:reklam_getirisi_uygulamasi/screens/player_screen.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (isHexApp) await FreeMesh.load(blueprints.first);
  });
  stillMenu();
  PremiumPass makePass() {
    final pass = PremiumPass();
    addTearDown(pass.dispose);
    return pass;
  }

  testWidgets(
    'Language applies immediately, survives restart and switches back',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Future<void> tapKey(String name) async {
        final item = find.byKey(ValueKey(name));
        await tester.ensureVisible(item);
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();
      await tapKey('menu_settings_button');
      await tapKey('language_settings');
      await tapKey('language_en');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('SETTINGS'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();
      expect(find.text('SETTINGS'), findsOneWidget);
      await tapKey(isHexApp ? 'free_mode_button' : 'menu_new_game_button');
      expect(find.text('Hard'), findsOneWidget);
      await tapKey('mode_new_game');
      expect(find.byKey(const ValueKey('player_name')), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('player_name')), 'MA');
      await tester.pump();
      expect(
        tester
            .widget<ElevatedButton>(find.byKey(const ValueKey('player_submit')))
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byKey(const ValueKey('player_name')), 'MAX');
      await tester.pump();
      await tapKey('player_submit');
      if (!isHexApp) {
        expect(find.textContaining('Ruby Heart'), findsOneWidget);
      }
      await tapKey('home_menu_button');
      await tapKey('menu_settings_button');
      await tapKey('language_settings');
      await tapKey('language_tr');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('AYARLAR'), findsOneWidget);
    },
  );
  testWidgets('Landing controls anchor below the enlarged heart', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in [
      const Size(320, 568),
      const Size(360, 640),
      const Size(390, 844),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump();
      final hero = find.byType(Glb3DViewer);
      final start = tester.getRect(
        find.byKey(
          ValueKey(isHexApp ? 'free_mode_button' : 'menu_new_game_button'),
        ),
      );
      final last = tester.getRect(
        find.byKey(const ValueKey('menu_settings_button')),
      );
      expect(tester.widget<Glb3DViewer>(hero).initialZoom, greaterThan(1.55));
      expect(tester.getSize(hero).height, greaterThan(size.height * .30));
      expect(tester.getRect(hero).bottom, lessThanOrEqualTo(start.top));
      expect(last.bottom, inInclusiveRange(size.height - 80, size.height));
      expect(tester.takeException(), isNull);
    }
  });

  if (!isHexApp) {
    testWidgets(
      'Settings persist, sound follows play, and home preserves the board',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        const channel = MethodChannel('com.nanogram3d.app/game_audio');
        final updates = <Map>[];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'configure') updates.add(call.arguments as Map);
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        await tester.pumpWidget(const Nanogram3DApp());
        await tester.pumpAndSettle();
        await tester.tap(find.text('AYARLAR'));
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .textContaining(RegExp('Ses ve Ortam', caseSensitive: false))
              .first,
        );
        await tester.pumpAndSettle();
        final slider = tester.widget<Slider>(find.byType(Slider).first);
        slider.onChanged!(0.25);
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('menu_new_game_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('mode_new_game')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('player_name')),
          'ADA',
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('player_submit')));
        await tester.pumpAndSettle();
        await tester.pumpAndSettle();
        expect(updates.last['effects'], 0.25);
        expect(updates.last['playing'], true);
        expect(updates.last['track'], 'game');
        await tester.pump(const Duration(seconds: 125));
        expect(updates.last.containsKey('speed'), isFalse);
        final clock = find.byKey(const ValueKey('elapsed_time'));
        final before = tester.widget<Text>(clock).data;
        expect(before, startsWith('02:'));
        final canvas = find.byType(VoxelCanvas3D);
        final state = tester.state<VoxelCanvas3DState>(canvas);
        final point = state.getPlatformCellScreenCenter(0, 2)!;
        await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
        await tester.pump();
        await tester.tapAt(tester.getTopLeft(canvas) + point);
        await tester.pumpAndSettle();
        expect(tester.widget<VoxelCanvas3D>(canvas).placed[0][2], isNotNull);
        // Relaunch must restore the board without asking for a player again.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(const Nanogram3DApp());
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('menu_new_game_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('mode_continue')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('saved_player_ADA')));
        await tester.pumpAndSettle();
        expect(tester.widget<VoxelCanvas3D>(canvas).placed[0][2], isNotNull);
        await tester.tap(find.byKey(const ValueKey('home_menu_button')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 30));
        expect(updates.last.containsKey('speed'), isFalse);
        expect(updates.last['playing'], true);
        expect(updates.last['track'], 'menu');
        await tester.tap(find.byKey(const ValueKey('menu_new_game_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('mode_continue')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('saved_player_ADA')));
        await tester.pumpAndSettle();
        expect(tester.widget<VoxelCanvas3D>(canvas).placed[0][2], isNotNull);
        await tester.tap(find.byKey(const ValueKey('home_menu_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('menu_new_game_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('mode_new_game')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('player_submit')),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('player_name')), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('player_name')),
          'ADA',
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('player_submit')));
        await tester.pumpAndSettle();
        expect(tester.widget<VoxelCanvas3D>(canvas).placed[0][2], isNull);
        final preferences = await SharedPreferences.getInstance();
        expect(preferences.getDouble('settings_effects_volume'), 0.25);
      },
    );
  }

  testWidgets('Menu labels show current edition with keys', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MenuScreen(
          solvedIds: const {},
          canContinueNano: false,
          canContinueHex: false,
          onContinue: () {},
          onNewGame: () {},
          onFreeMode: () {},
          onFreeContinue: () {},
          onPremium: () {},
          pass: makePass(),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(
          ValueKey(isHexApp ? 'free_mode_button' : 'menu_new_game_button'),
        ),
        matching: find.text(isHexApp ? 'Hekzagram 3D' : 'Nanogram 3D'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        ValueKey(isHexApp ? 'menu_new_game_button' : 'free_mode_button'),
      ),
      findsNothing,
    );
  });

  testWidgets(
    'LeaderboardScreen shows current mode top 10 board without tabs',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'record:ALI:p1': 950,
        'hex_record:VELI:house': 820,
      });

      await tester.pumpWidget(const MaterialApp(home: LeaderboardScreen()));
      await tester.pumpAndSettle();

      if (isHexApp) {
        expect(find.text('VELI'), findsOneWidget);
        expect(find.text('Beşik Çatılı Ev'), findsOneWidget);
        expect(find.text('820'), findsOneWidget);
        expect(find.text('ALI'), findsNothing);
        expect(find.text('Nanogram 3D'), findsNothing);
      } else {
        expect(find.text('ALI'), findsOneWidget);
        expect(find.text('950'), findsOneWidget);
        expect(find.text('VELI'), findsNothing);
        expect(find.text('Hekzagram 3D'), findsNothing);
      }
    },
  );

  testWidgets(
    'Home has no OYUNA DEVAM ET and both mode buttons open full-screen mode route',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();

      expect(find.text('OYUNA DEVAM ET'), findsNothing);

      final key = isHexApp ? 'free_mode_button' : 'menu_new_game_button';
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.byKey(const ValueKey('mode_new_game')), findsOneWidget);
      expect(find.byKey(const ValueKey('mode_continue')), findsOneWidget);
      expect(
        tester
            .widget<NeonMenuButton>(find.byKey(const ValueKey('mode_continue')))
            .enabled,
        isFalse,
      );
      expect(
        tester
            .widget<NeonMenuButton>(find.byKey(const ValueKey('mode_new_game')))
            .enabled,
        isTrue,
      );
      expect(find.byKey(const ValueKey('difficulty_easy')), findsOneWidget);
      expect(find.byKey(const ValueKey('difficulty_hard')), findsOneWidget);
      expect(
        find.text('Hata yaparsan doğru blokların yerinde kalır.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('difficulty_hard')));
      await tester.pumpAndSettle();
      expect(
        find.text('Hata yaparsan bu modele baştan başlarsın.'),
        findsOneWidget,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mode_new_game')), findsNothing);
    },
  );

  testWidgets(
    'Mode route initializes difficulty per mode and calls onDifficultyChanged before game callbacks',
    (tester) async {
      final events = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: MenuScreen(
            solvedIds: const {},
            canContinueNano: true,
            canContinueHex: true,
            nanogramHard: false,
            hexHard: true,
            onDifficultyChanged: (hex, hard) => events.add('diff:$hex:$hard'),
            onNewGame: () => events.add('new'),
            onContinue: () => events.add('continue'),
            onFreeMode: () => events.add('free_new'),
            onFreeContinue: () => events.add('free_continue'),
            onPremium: () {},
            pass: makePass(),
          ),
        ),
      );
      await tester.pump();

      if (!isHexApp) {
        await tester.tap(find.byKey(const ValueKey('menu_new_game_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Hata yaparsan doğru blokların yerinde kalır.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('difficulty_hard')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('mode_new_game')));
        await tester.pumpAndSettle();
        expect(events, ['diff:false:true', 'new']);
      } else {
        await tester.tap(find.byKey(const ValueKey('free_mode_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Hata yaparsan bu modele baştan başlarsın.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('difficulty_easy')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('mode_continue')));
        await tester.pumpAndSettle();
        expect(events, ['diff:true:false', 'free_continue']);
      }
    },
  );

  testWidgets(
    'Menu offers one game and Settings, with Premium and reset inside Settings',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = GameSettingsController();
      addTearDown(settings.dispose);
      final pass = makePass();
      pass.syncBundle(true);
      var premiumTaps = 0;
      await tester.pumpWidget(
        GameSettingsScope(
          controller: settings,
          child: MaterialApp(
            home: MenuScreen(
              solvedIds: const {},
              pass: pass,
              onPremium: () => premiumTaps++,
              onContinue: () {},
              onNewGame: () {},
              onFreeMode: () {},
              onFreeContinue: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(
          ValueKey(isHexApp ? 'free_mode_button' : 'menu_new_game_button'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          ValueKey(isHexApp ? 'menu_new_game_button' : 'free_mode_button'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('menu_settings_button')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('menu_premium')), findsNothing);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('menu_settings_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('menu_premium')), findsOneWidget);
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('menu_premium')));
      await tester.pump();
      expect(premiumTaps, 1);
      final reset = find.byKey(const ValueKey('reset_data'));
      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey(isHexApp ? 'reset_hex' : 'reset_nano')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey(isHexApp ? 'reset_nano' : 'reset_hex')),
        findsNothing,
      );
    },
  );
}
