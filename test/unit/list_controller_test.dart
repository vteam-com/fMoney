import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/list_controller.dart';

/// Number of rows in the scrolled list.
const int _rowCount = 100;

/// Height of each row of the scrolled list.
const double _rowHeight = 50;

/// Pumps a list of [_rowCount] rows scrolled by [controller].
Future<void> _pumpList(WidgetTester tester, ListController controller) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: 500,
        child: ListView.builder(
          controller: controller.scrollController,
          itemCount: _rowCount,
          itemExtent: _rowHeight,
          itemBuilder: (BuildContext _, int index) => Text('$index'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('scrolls to the bottom, an index and back to the top, tracking the position', (
    WidgetTester tester,
  ) async {
    final ListController controller = ListControllerMain();
    addTearDown(controller.dispose);
    await _pumpList(tester, controller);
    final double maxExtent = controller.scrollController.position.maxScrollExtent;

    controller.scrollToBottom();
    await tester.pumpAndSettle();
    expect(controller.scrollPosition.value, maxExtent);

    expect(controller.getOffsetOfIndex(10, _rowCount), maxExtent / _rowCount * 10);
    controller.scrollToIndex(10, _rowCount);
    await tester.pumpAndSettle();
    expect(controller.scrollPosition.value, maxExtent / _rowCount * 10);

    controller.scrollToTop();
    await tester.pumpAndSettle();
    expect(controller.scrollPosition.value, 0);
  });
}
