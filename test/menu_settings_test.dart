import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  testWidgets(
    'Settings persist, sound follows play, and home preserves the board',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      const channel = MethodChannel('com.reklamgetirisi/game_audio');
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
      final slider = tester.widget<Slider>(find.byType(Slider).first);
      slider.onChanged!(0.25);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('play_button')));
      await tester.pumpAndSettle();
      expect(updates.last['effects'], 0.25);
      expect(updates.last['playing'], true);
      expect(updates.last['track'], 'game');
      final canvas = find.byType(VoxelCanvas3D);
      final state = tester.state<VoxelCanvas3DState>(canvas);
      final point = state.getPlatformCellScreenCenter(0, 2)!;
      await tester.tapAt(tester.getTopLeft(canvas) + point);
      await tester.pumpAndSettle();
      expect(tester.widget<VoxelCanvas3D>(canvas).placed[0][2], isNotNull);
      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      expect(updates.last['playing'], true);
      expect(updates.last['track'], 'menu');
      await tester.tap(find.byKey(const ValueKey('play_button')));
      await tester.pumpAndSettle();
      expect(tester.widget<VoxelCanvas3D>(canvas).placed[0][2], isNotNull);
      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu_new_game_button')));
      await tester.pumpAndSettle();
      expect(tester.widget<VoxelCanvas3D>(canvas).placed[0][2], isNull);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getDouble('settings_effects_volume'), 0.25);
    },
  );
}
