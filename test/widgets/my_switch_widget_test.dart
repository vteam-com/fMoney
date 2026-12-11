import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/pure/my_switch_widget.dart';

/// Pumps a [MySwitch] at [value] that records each flip in [flips], or a disabled one when [flips] is null.
Future<void> _pumpSwitch(WidgetTester tester, {required bool value, List<bool>? flips}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: MySwitch(value: value, onChanged: flips?.add),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('tapping flips it, and the knob is glass while it slides across', (WidgetTester tester) async {
    final List<bool> flips = <bool>[];
    await _pumpSwitch(tester, value: false, flips: flips);
    expect(find.byType(LiquidGlass), findsNothing);

    await tester.tap(find.byType(MySwitch));
    await tester.pump();
    expect(flips, <bool>[true]);
    expect(find.byType(LiquidGlass), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(LiquidGlass), findsNothing);
  });

  testWidgets('dragging the knob across flips it; dragging it back does not', (WidgetTester tester) async {
    final List<bool> flips = <bool>[];
    await _pumpSwitch(tester, value: false, flips: flips);

    final TestGesture gesture = await tester.startGesture(tester.getCenter(find.byType(MySwitch)));
    await gesture.moveBy(const Offset(20, 0));
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    expect(find.byType(LiquidGlass), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(flips, <bool>[true]);

    final TestGesture back = await tester.startGesture(tester.getCenter(find.byType(MySwitch)));
    await back.moveBy(const Offset(20, 0));
    await back.moveBy(const Offset(-20, 0));
    await back.up();
    await tester.pumpAndSettle();
    expect(flips, <bool>[true]);
  });

  testWidgets('the keyboard flips it once focused', (WidgetTester tester) async {
    final List<bool> flips = <bool>[];
    await _pumpSwitch(tester, value: true, flips: flips);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(flips, <bool>[false]);
  });

  testWidgets('a disabled switch ignores taps and says so to screen readers', (WidgetTester tester) async {
    await _pumpSwitch(tester, value: true);

    await tester.tap(find.byType(MySwitch));
    await tester.pump();

    expect(find.byType(LiquidGlass), findsNothing);
    expect(
      tester.getSemantics(find.byType(MySwitch)),
      matchesSemantics(hasToggledState: true, isToggled: true, hasEnabledState: true),
    );
  });
}
