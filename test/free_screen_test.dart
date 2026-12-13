import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_screen.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('FreeScreen random, front view place, persist, and reset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: FreeScreen(player: 'TestPlayer')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FreeView), findsOneWidget);
    final initialModel = tester.widget<FreeView>(find.byType(FreeView)).model;
    expect(initialModel.id, blueprints.first.id);

    await tester.tap(find.byKey(const ValueKey('random_model')));
    await tester.pumpAndSettle();

    final randomView = tester.widget<FreeView>(find.byType(FreeView));
    final activeModel = randomView.model;
    expect(activeModel.id, isNot(initialModel.id));

    await tester.tap(find.byKey(const ValueKey('side_front')));
    await tester.pumpAndSettle();

    final box = tester.renderObject<RenderBox>(find.byType(FreeView));
    final proj = FreeProjection(
      activeModel,
      box.size,
      ViewSide.front.yaw,
      ViewSide.front.pitch,
    );
    final targetCell = activeModel.cells.entries
        .firstWhere((e) => (e.value.$1, e.value.$2) == randomView.tool)
        .key;
    final tapPos = box.localToGlobal(proj.centerOf(targetCell));

    await tester.tapAt(tapPos);
    await tester.pumpAndSettle();
    if (tester.widget<FreeView>(find.byType(FreeView)).placed.isEmpty) {
      await tester.tapAt(tapPos);
      await tester.pumpAndSettle();
    }

    final placedCount = tester
        .widget<FreeView>(find.byType(FreeView))
        .placed
        .length;
    expect(placedCount, greaterThan(0));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      const MaterialApp(home: FreeScreen(player: 'TestPlayer')),
    );
    await tester.pumpAndSettle();

    final reopenedView = tester.widget<FreeView>(find.byType(FreeView));
    expect(reopenedView.model.id, activeModel.id);
    expect(reopenedView.placed.length, placedCount);

    await tester.tap(find.byIcon(Icons.restart_alt));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sıfırdan başla'));
    await tester.pumpAndSettle();

    expect(tester.widget<FreeView>(find.byType(FreeView)).placed, isEmpty);
  });
}
