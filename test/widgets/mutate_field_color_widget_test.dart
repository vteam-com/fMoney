import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pickers/mutate_field_color_widget.dart';
import 'package:money/widgets/pure/my_slider_widget.dart';

void main() {
  testWidgets('in a narrow column the sliders sit under the code, full width, and both edit the color', (
    WidgetTester tester,
  ) async {
    final List<String> edits = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 240,
              child: MutateFieldColor(colorAsHex: '#000000', onEdited: edits.add),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final Rect code = tester.getRect(find.byType(EditableText));
    final Rect hue = tester.getRect(find.byType(MySlider).first);
    expect(hue.top, greaterThan(code.bottom), reason: 'the sliders are below the code');
    expect(hue.width, moreOrLessEquals(240, epsilon: 1), reason: 'the sliders get the whole width');

    await tester.enterText(find.byType(EditableText), '#FF0000');
    await tester.pump();
    expect(edits.last, '#FF0000');

    await tester.tapAt(hue.center);
    await tester.pump();
    expect(edits.last, isNot('#FF0000'), reason: 'picking a hue writes its code');
    expect(edits.last, startsWith('#'));
  });
}
