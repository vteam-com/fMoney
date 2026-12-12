import 'package:flutter_test/flutter_test.dart';
import 'package:money/views/home/ai/suggestions/suggestion_apply_all_controller.dart';

void main() {
  testWidgets('a fix of all the rows that fails brings the rows and buttons back', (WidgetTester tester) async {
    final SuggestionApplyAllController controller = SuggestionApplyAllController();
    addTearDown(controller.dispose);
    int resets = 0;
    controller.attach(Object(), play: (Duration _) async {}, reset: () => resets++);

    await expectLater(controller.run(() => throw StateError('edit failed')), throwsStateError);

    expect(controller.isRunning, isFalse);
    expect(controller.isBusy, isFalse);
    expect(resets, 1);
  });

  testWidgets('the controller is busy while one row is being fixed on its own', (WidgetTester tester) async {
    final SuggestionApplyAllController controller = SuggestionApplyAllController();
    addTearDown(controller.dispose);
    final Object row = Object();
    bool wasBusy = false;

    await controller.runRowFix(row, () async => wasBusy = controller.isBusy);

    expect(wasBusy, isTrue);
    expect(controller.isBusy, isFalse);
    expect(controller.isRunning, isFalse);
  });
}
