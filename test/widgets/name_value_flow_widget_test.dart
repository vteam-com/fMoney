import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/name_value_flow_widget.dart';

/// Pumps a [NameValueFlow] [width] wide that should fit [visibleHeight], of [count] entries labelled 'Label n' with
/// the values 'Value n'.
Future<void> _pumpFlow(
  WidgetTester tester, {
  required double width,
  double visibleHeight = double.infinity,
  int count = 16,
}) async {
  tester.view.physicalSize = const Size(2000, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: SingleChildScrollView(
              child: NameValueFlow(
                visibleHeight: visibleHeight,
                entries: <NameValueEntry>[
                  for (int index = 0; index < count; index++) (label: 'Label $index', value: Text('Value $index')),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('narrow, each entry is a row: the label at the start, the value at the end', (WidgetTester tester) async {
    await _pumpFlow(tester, width: 300);

    expect(tester.takeException(), isNull);
    final Rect label = tester.getRect(find.text('Label 0'));
    final Rect value = tester.getRect(find.text('Value 0'));
    expect(value.center.dy, moreOrLessEquals(label.center.dy, epsilon: 1));
    expect(value.right, moreOrLessEquals(300, epsilon: 1));
    expect(tester.getRect(find.text('Label 1')).top, greaterThan(label.bottom));
    expect(find.byType(Divider), findsNWidgets(15));
  });

  testWidgets('with room to spare below, a width under the widest column stays one column', (
    WidgetTester tester,
  ) async {
    await _pumpFlow(tester, width: 900, visibleHeight: 2000);

    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('Label 1')).top, greaterThan(tester.getRect(find.text('Label 0')).bottom));
    expect(
      tester.getRect(find.text('Value 0')).center.dy,
      moreOrLessEquals(tester.getRect(find.text('Label 0')).center.dy, epsilon: 1),
    );
  });

  testWidgets('however tall the room, a column is never wider than the widest', (WidgetTester tester) async {
    // 1200 is wider than one column may be, so the fields take two, each label a caption above its value.
    await _pumpFlow(tester, width: 1200);

    expect(tester.takeException(), isNull);
    final Rect first = tester.getRect(find.text('Label 0'));
    expect(tester.getRect(find.text('Label 1')).top, first.top);
    expect(tester.getRect(find.text('Label 2')).left, first.left);
    expect(tester.getRect(find.text('Label 2')).top, greaterThan(first.bottom));
    final Rect value = tester.getRect(find.text('Value 0'));
    expect(value.left, first.left);
    expect(value.top, greaterThanOrEqualTo(first.bottom));
    expect(find.byType(Divider), findsNWidgets(7));
  });

  testWidgets('a short room spreads the entries into more columns until their rows fit it', (
    WidgetTester tester,
  ) async {
    // Two or three columns leave rows below 300; four columns of four rows fit.
    await _pumpFlow(tester, width: 1200, visibleHeight: 300);

    expect(tester.takeException(), isNull);
    final Rect first = tester.getRect(find.text('Label 0'));
    for (int index = 1; index < 4; index++) {
      expect(tester.getRect(find.text('Label $index')).top, first.top, reason: 'Label $index shares the first row');
    }
    expect(tester.getRect(find.text('Label 4')).left, first.left);
    expect(find.byType(Divider), findsNWidgets(3));
  });

  testWidgets('a room too short for any columns gets the most the width holds, the last row partly empty', (
    WidgetTester tester,
  ) async {
    // Five fit across 1200, and 7 entries take 2 rows: evened out, 4 columns, the second row holding 3.
    await _pumpFlow(tester, width: 1200, visibleHeight: 10, count: 7);

    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('Label 3')).top, tester.getRect(find.text('Label 0')).top);
    expect(tester.getRect(find.text('Label 4')).left, tester.getRect(find.text('Label 0')).left);
    expect(tester.getRect(find.text('Label 6')).left, tester.getRect(find.text('Label 2')).left);
  });

  testWidgets('without entries it shows nothing', (WidgetTester tester) async {
    await _pumpFlow(tester, width: 300, count: 0);

    expect(tester.takeException(), isNull);
    expect(find.byType(Text), findsNothing);
    expect(find.byType(Divider), findsNothing);
  });
}
