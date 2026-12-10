import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Pumps [button] alone on a page.
Future<void> _pumpButton(WidgetTester tester, MyButton button) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: Center(child: button)),
    ),
  );
}

/// Returns the background color of the one [CupertinoButton] on the page; null for a borderless button.
Color? _background(WidgetTester tester) => tester.widget<CupertinoButton>(find.byType(CupertinoButton)).color;

void main() {
  testWidgets('a plain button is borderless text that runs its action', (WidgetTester tester) async {
    int presses = 0;
    await _pumpButton(tester, MyButton(text: 'Read more', onPressed: () => presses++, isPlain: true));

    expect(_background(tester), isNull);
    await tester.tap(find.text('Read more'));
    expect(presses, 1);
  });

  testWidgets('a plain button without an action is disabled', (WidgetTester tester) async {
    await _pumpButton(tester, const MyButton(text: 'Current level', onPressed: null, isPlain: true));

    expect(tester.widget<CupertinoButton>(find.byType(CupertinoButton)).enabled, isFalse);
  });

  test('a button cannot be both primary and plain', () {
    expect(() => MyButton(text: 'x', onPressed: () {}, isPrimary: true, isPlain: true), throwsAssertionError);
  });
}
