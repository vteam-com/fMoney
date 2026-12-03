import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/scroll_end_helper.dart';

void main() {
  testWidgets('lands on the last item of a lazily built list whose items vary in height', (WidgetTester tester) async {
    final ScrollController controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ListView.builder(
          controller: controller,
          itemCount: 200,
          // Later items are taller, so the end estimated from the first ones falls short.
          itemBuilder: (BuildContext _, int index) => SizedBox(height: 20.0 + index, child: Text('item $index')),
        ),
      ),
    );

    jumpToScrollEnd(controller);
    await tester.pumpAndSettle();

    expect(find.text('item 199'), findsOneWidget);
    expect(controller.position.pixels, controller.position.maxScrollExtent);
  });
}
