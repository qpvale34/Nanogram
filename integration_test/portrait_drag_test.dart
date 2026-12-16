import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/drag_test.dart' as drag;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Portrait even with landscape system rotation', (tester) async {
    await tester.pumpAndSettle();
    final size = tester.view.physicalSize;
    expect(size.height, greaterThan(size.width));
  });
  drag.main();
}
