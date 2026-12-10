import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';

/// Pumps a dropdown of two sizes showing 'Small', with 'Large' detailed as '2 GB', and opens its menu.
Future<void> _pumpOpenMenu(WidgetTester tester, List<String> picks) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: MyDropdown<String>(
            value: 'small',
            items: const <String, String>{'small': 'Small', 'large': 'Large'},
            itemDetails: const <String, String>{'large': '2 GB'},
            onChanged: picks.add,
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Small'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the menu checks the chosen item only', (WidgetTester tester) async {
    await _pumpOpenMenu(tester, <String>[]);

    Finder row(String value) =>
        find.descendant(of: find.byType(PopupMenuItem<String>), matching: find.text(value)).last;
    Finder checkIn(String value) => find.descendant(
      of: find.ancestor(of: row(value), matching: find.byType(PopupMenuItem<String>)),
      matching: find.byIcon(CupertinoIcons.checkmark),
    );
    expect(checkIn('Small'), findsOneWidget);
    expect(checkIn('Large'), findsNothing);
  });

  testWidgets('an item detail shows in its menu row, and picking reports the value', (WidgetTester tester) async {
    final List<String> picks = <String>[];
    await _pumpOpenMenu(tester, picks);

    expect(find.text('2 GB'), findsOneWidget);
    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();

    expect(picks, <String>['large']);
  });
}
