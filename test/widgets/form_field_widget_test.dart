import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/form_field_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

/// Pumps [children] in a column on a page [width] wide.
Future<void> _pump(WidgetTester tester, List<Widget> children, {double width = 800}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    ),
  );
}

/// Returns the corner radius of the filled background of the text field holding [key].
double _fieldRadius(WidgetTester tester, Key key) {
  final CupertinoTextField field = tester.widget<CupertinoTextField>(
    find.descendant(of: find.byKey(key), matching: find.byType(CupertinoTextField)),
  );
  return (field.decoration!.borderRadius! as BorderRadius).topLeft.x;
}

void main() {
  testWidgets('every form control is captioned the same way: small secondary text above it', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <Widget>[
      const MyTextInput(hintText: 'Symbol'),
      MyDropdown<int>(value: 1, label: 'Language', items: const <int, String>{1: 'English'}, onChanged: (int _) {}),
      myFormField(title: 'Category', child: const SizedBox(height: 20)),
    ]);

    final TextStyle? reference = tester.widget<Text>(find.text('Category')).style;
    for (final String caption in <String>['Symbol', 'Language', 'Category']) {
      final Text text = tester.widget<Text>(find.text(caption).first);
      expect(text.style?.fontSize, SizeForText.small, reason: caption);
      expect(text.style?.color, reference?.color, reason: caption);
    }
    // the pop-up button's caption sits above its glass, not inside it where the capsule would clip it
    expect(find.ancestor(of: find.text('Language'), matching: find.byType(LiquidGlass)), findsNothing);
    expect(
      tester.getBottomLeft(find.text('Language')).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(LiquidGlass)).dy),
    );
  });

  testWidgets('a text field is as tall as a pop-up button, a capsule on one line and a card on several', (
    WidgetTester tester,
  ) async {
    await _pump(tester, <Widget>[
      const MyTextInput(key: Key('single'), isDense: true),
      const MyTextInput(key: Key('multi'), isDense: true, minLines: 2, maxLines: 4),
      MyDropdown<int>(key: const Key('popup'), value: 1, items: const <int, String>{1: 'x'}, onChanged: (int _) {}),
    ]);

    expect(
      tester.getSize(find.byKey(const Key('single'))).height,
      tester.getSize(find.byKey(const Key('popup'))).height,
    );
    expect(_fieldRadius(tester, const Key('single')), SizeForRadius.capsule);
    expect(_fieldRadius(tester, const Key('multi')), SizeForRadius.card);
  });

  testWidgets('a multi-line field takes several lines and new lines', (WidgetTester tester) async {
    final TextEditingController controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pump(tester, <Widget>[
      MyTextInput(
        controller: controller,
        isDense: true,
        minLines: 1,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
      ),
    ]);
    final double oneLine = tester.getSize(find.byType(CupertinoTextField)).height;

    await tester.enterText(find.byType(CupertinoTextField), 'one\ntwo\nthree');
    await tester.pump();

    expect(controller.text, 'one\ntwo\nthree');
    expect(tester.getSize(find.byType(CupertinoTextField)).height, greaterThan(oneLine));
  });

  testWidgets('a search field shows a magnifier and its hint only as a placeholder', (WidgetTester tester) async {
    final List<String> typed = <String>[];
    await _pump(tester, <Widget>[MyTextInput.search(hintText: 'Filter', onChanged: typed.add)]);

    expect(find.byIcon(CupertinoIcons.search), findsOneWidget);
    // no caption: the only "Filter" is the placeholder inside the field
    expect(find.text('Filter'), findsOneWidget);
    expect(find.descendant(of: find.byType(CupertinoTextField), matching: find.text('Filter')), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField), 'bon');
    expect(typed, <String>['bon']);
  });

  testWidgets('a caption with a detail fills its box with the control below it', (WidgetTester tester) async {
    await _pump(tester, <Widget>[
      SizedBox(
        height: 300,
        child: myFormField(
          title: 'Amounts',
          detail: '2 lines',
          fillHeight: true,
          child: const MyTextInput(key: Key('values'), isDense: true, maxLines: null, expands: true),
        ),
      ),
    ]);

    expect(find.text('2 lines'), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('values'))).height, greaterThan(250));
  });

  for (final double width in <double>[320, 1000]) {
    testWidgets('captioned controls fit a ${width.toInt()} pixel wide form', (WidgetTester tester) async {
      await _pump(tester, width: width, <Widget>[
        const MyTextInput(hintText: 'A caption long enough to wrap on a narrow phone screen and then some more'),
        MyDropdown<int>(
          value: 1,
          label: 'Language',
          expand: true,
          items: const <int, String>{1: 'A choice long enough to need ellipsis on a narrow phone screen'},
          onChanged: (int _) {},
        ),
        const MyTextInput.search(hintText: 'Filter'),
      ]);

      expect(tester.takeException(), isNull);
    });
  }
}
