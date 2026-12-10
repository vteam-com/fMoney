import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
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

  testWidgets('MyIconButton swaps to its hover color while the mouse is over it', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: MyIconButton(
              icon: Icons.delete,
              onPressed: () {},
              tooltip: 'Delete',
              color: Colors.blue,
              hoverColor: Colors.red,
            ),
          ),
        ),
      ),
    );
    Color? tint() => tester.widget<CupertinoButton>(find.byType(CupertinoButton)).foregroundColor;
    expect(tint(), Colors.blue);

    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(MyIconButton)));
    await tester.pump();
    expect(tint(), Colors.red);

    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(tint(), Colors.blue);
  });
}
