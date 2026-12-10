import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/labeled_switch_widget.dart';

/// Pumps a [LabeledSwitch] captioned 'Include closed' that starts at [value] and records each flip in [flips].
Future<void> _pumpSwitch(WidgetTester tester, {required bool value, required List<bool> flips}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: LabeledSwitch(label: 'Include closed', value: value, onChanged: flips.add),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('puts the label before the switch, as in Apple settings', (WidgetTester tester) async {
    await _pumpSwitch(tester, value: false, flips: <bool>[]);

    expect(
      tester.getCenter(find.text('Include closed')).dx,
      lessThan(tester.getCenter(find.byType(CupertinoSwitch)).dx),
    );
  });

  testWidgets('tapping the label flips the switch', (WidgetTester tester) async {
    final List<bool> flips = <bool>[];
    await _pumpSwitch(tester, value: false, flips: flips);

    await tester.tap(find.text('Include closed'));

    expect(flips, <bool>[true]);
  });

  testWidgets('tapping the switch flips it', (WidgetTester tester) async {
    final List<bool> flips = <bool>[];
    await _pumpSwitch(tester, value: true, flips: flips);

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    expect(flips, <bool>[false]);
  });
}
