import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/three_part_label_widget.dart';

void main() {
  /// Pumps [label] inside [wrap] and returns the layout error it threw, if any.
  Future<Object?> pumpLabel(WidgetTester tester, Widget Function(Widget) wrap, ThreePartLabel label) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: wrap(label))));
    return tester.takeException();
  }

  testWidgets('a long label in a narrow menu wraps instead of overflowing', (WidgetTester tester) async {
    // The French "Check for updates..." menu item, without a shortcut, in a popup menu's maximum width.
    final Object? error = await pumpLabel(
      tester,
      (Widget label) => Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 256, child: label),
      ),
      const ThreePartLabel(icon: Icon(Icons.update), text1: 'Rechercher des mises à jour... encore', small: true),
    );
    expect(error, isNull);
  });

  testWidgets('a label in a header row sizes to its content', (WidgetTester tester) async {
    final Object? error = await pumpLabel(
      tester,
      (Widget label) => Row(
        children: <Widget>[
          IntrinsicWidth(child: Row(children: <Widget>[label])),
        ],
      ),
      const ThreePartLabel(text1: 'Transactions', text2: '42'),
    );
    expect(error, isNull);
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('no gap follows the first text when there is no second text', (WidgetTester tester) async {
    await pumpLabel(tester, (Widget label) => Center(child: label), const ThreePartLabel(text1: 'Settings'));
    expect(tester.getSize(find.byType(ThreePartLabel)).width, tester.getSize(find.text('Settings')).width);
  });
}
