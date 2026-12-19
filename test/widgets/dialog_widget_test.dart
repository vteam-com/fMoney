import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  /// Pumps a [MyAlertDialog] with two actions in a window [width] wide.
  Future<void> pumpDialog(
    WidgetTester tester,
    double width, {
    bool isCompact = false,
    int buttonCount = 2,
    String lastCaption = '',
  }) async {
    setTestWindowSize(tester, Size(width, 800));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyAlertDialog(
            title: 'Title',
            isCompact: isCompact,
            actions: <Widget>[
              for (int i = 1; i <= buttonCount; i++)
                TextButton(
                  onPressed: () {},
                  child: Text(i == buttonCount && lastCaption.isNotEmpty ? lastCaption : 'Button $i'),
                ),
            ],
            child: const SizedBox(width: double.infinity, child: Text('Body')),
          ),
        ),
      ),
    );
  }

  testWidgets('the dialog frame lays its actions out in the shared end-aligned row', (WidgetTester tester) async {
    await pumpDialog(tester, 1100);

    final OverflowBar row = tester.widget<OverflowBar>(find.byType(OverflowBar));
    expect(row.alignment, MainAxisAlignment.end);
    expect(row.overflowAlignment, OverflowBarAlignment.end);
    expect(row.spacing, SizeForPadding.large);
    expect(tester.widget<Dialog>(find.byType(Dialog)).insetPadding, isNull);
  });

  testWidgets('a compact alert is see-through glass that floats over the page', (WidgetTester tester) async {
    await pumpDialog(tester, 1100, isCompact: true);

    final LiquidGlass glass = tester.widget<LiquidGlass>(find.byType(LiquidGlass));
    expect(glass.floatsOverContent, isTrue);
    expect(glass.tint!.a, lessThan(1));
  });

  testWidgets('a sheet is opaque, so its form reads over any page', (WidgetTester tester) async {
    await pumpDialog(tester, 1100);

    final LiquidGlass glass = tester.widget<LiquidGlass>(find.byType(LiquidGlass));
    expect(glass.floatsOverContent, isFalse);
    expect(glass.tint!.a, 1);
  });

  testWidgets('on a small screen the dialog frame spans the window', (WidgetTester tester) async {
    await pumpDialog(tester, 400);

    expect(tester.widget<Dialog>(find.byType(Dialog)).insetPadding, EdgeInsets.zero);
  });

  testWidgets('the buttons keep the content side and bottom margins', (WidgetTester tester) async {
    await pumpDialog(tester, 1100);

    final Rect dialog = tester.getRect(find.descendant(of: find.byType(Dialog), matching: find.byType(Material)).first);
    final Rect body = tester.getRect(find.text('Body'));
    final Rect lastButton = tester.getRect(find.byType(TextButton).last);
    expect(body.left - dialog.left, SizeForPadding.huge);
    expect(dialog.right - lastButton.right, SizeForPadding.huge);
    expect(dialog.bottom - lastButton.bottom, SizeForPadding.huge);
  });

  testWidgets('a compact alert puts two buttons side by side in equal widths', (WidgetTester tester) async {
    await pumpDialog(tester, 1100, isCompact: true);

    final Rect first = tester.getRect(find.byType(TextButton).first);
    final Rect second = tester.getRect(find.byType(TextButton).last);
    expect(first.width, second.width);
    expect(first.top, second.top);
    expect(second.left - first.right, SizeForPadding.normal);
  });

  testWidgets('a compact alert stacks three buttons with the default on top', (WidgetTester tester) async {
    await pumpDialog(tester, 1100, isCompact: true, buttonCount: 3);

    final double defaultTop = tester.getRect(find.widgetWithText(TextButton, 'Button 3')).top;
    final double firstTop = tester.getRect(find.widgetWithText(TextButton, 'Button 1')).top;
    expect(defaultTop, lessThan(firstTop));
    expect(
      tester.getRect(find.widgetWithText(TextButton, 'Button 3')).width,
      tester.getRect(find.widgetWithText(TextButton, 'Button 1')).width,
    );
  });

  for (final double width in <double>[1100, 400]) {
    testWidgets('at $width wide a compact alert stacks two buttons when a caption would wrap', (
      WidgetTester tester,
    ) async {
      const String longCaption = 'Change every one of these transactions to the right account';
      await pumpDialog(tester, width, isCompact: true, lastCaption: longCaption);

      final Rect cancel = tester.getRect(find.widgetWithText(TextButton, 'Button 1'));
      final Rect action = tester.getRect(find.widgetWithText(TextButton, longCaption));
      expect(action.bottom, lessThan(cancel.top));
      expect(action.width, cancel.width);
      expect(action.left, cancel.left);
      expect(tester.takeException(), isNull);
    });
  }
}
