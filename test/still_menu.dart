import 'package:flutter_test/flutter_test.dart';

/// Menus rotate indefinitely. Navigation tests use the reduced-motion setting
/// so pumpAndSettle waits only for finite transitions.
void stillMenu() {
  final dispatcher =
      TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
  setUp(() {
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  });
}
