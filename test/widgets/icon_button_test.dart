import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/icon_button.dart';

void main() {
  testWidgets('MyIconButton shows the tooltip it is given', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyIconButton(icon: Icons.delete, onPressed: () {}, tooltip: 'Delete'),
        ),
      ),
    );

    expect(find.byTooltip('Delete'), findsOneWidget);
  });

  testWidgets('MyIconButton calls onPressed when tapped', (WidgetTester tester) async {
    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyIconButton(icon: Icons.delete, onPressed: () => taps++, tooltip: 'Delete'),
        ),
      ),
    );

    await tester.tap(find.byType(MyIconButton));
    expect(taps, 1);
  });

  testWidgets('MyIconButton compact is smaller than the default', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              MyIconButton(key: const Key('normal'), icon: Icons.delete, onPressed: () {}, tooltip: 'Delete'),
              MyIconButton(
                key: const Key('compact'),
                icon: Icons.delete,
                onPressed: () {},
                tooltip: 'Delete',
                compact: true,
              ),
            ],
          ),
        ),
      ),
    );

    final Size normal = tester.getSize(find.byKey(const Key('normal')));
    final Size compact = tester.getSize(find.byKey(const Key('compact')));
    expect(compact.height, lessThan(normal.height));
  });
}
