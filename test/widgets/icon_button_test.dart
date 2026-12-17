import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/popup_menu_icon_button.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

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

  testWidgets('MyIconButton is a glass circle, plain when compact or when it already sits on glass', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              MyIconButton(key: const Key('alone'), icon: Icons.delete, onPressed: () {}, tooltip: 'Delete'),
              MyIconButton(
                key: const Key('inline'),
                icon: Icons.delete,
                onPressed: () {},
                tooltip: 'Delete',
                compact: true,
              ),
              GlassGroup(
                children: <Widget>[
                  MyIconButton(key: const Key('grouped'), icon: Icons.delete, onPressed: () {}, tooltip: 'Delete'),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    int glassAround(String key) =>
        find.ancestor(of: find.byKey(Key(key)), matching: find.byType(LiquidGlass)).evaluate().length +
        find.descendant(of: find.byKey(Key(key)), matching: find.byType(LiquidGlass)).evaluate().length;
    expect(glassAround('alone'), 1);
    expect(glassAround('inline'), 0);
    // only the group's glass: Apple never stacks glass on glass
    expect(glassAround('grouped'), 1);
  });

  testWidgets('myPopupMenuIconButton is a glass circle that opens its menu', (WidgetTester tester) async {
    final List<int> picks = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: myPopupMenuIconButton(
            icon: Icons.menu,
            tooltip: 'Menu',
            list: <PopupMenuItem<int>>[const PopupMenuItem<int>(value: 7, child: Text('Seven'))],
            onSelected: picks.add,
          ),
        ),
      ),
    );

    expect(find.byType(LiquidGlass), findsOneWidget);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seven'));
    await tester.pumpAndSettle();
    expect(picks, <int>[7]);
  });

  testWidgets('a glass group without buttons draws nothing', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: GlassGroup(children: <Widget>[])),
        ),
      ),
    );

    expect(find.byType(LiquidGlass), findsNothing);
    expect(tester.getSize(find.byType(GlassGroup)), Size.zero);
  });

  testWidgets('myPopupMenuIconButton is a MyIconButton: in a group it shares the glass, and its menu opens under it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GlassGroup(
              children: <Widget>[
                myPopupMenuIconButton(
                  icon: Icons.menu,
                  tooltip: 'Menu',
                  list: <PopupMenuItem<int>>[const PopupMenuItem<int>(value: 7, child: Text('Seven'))],
                  onSelected: (int _) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(MyIconButton), findsOneWidget);
    expect(find.byType(LiquidGlass), findsOneWidget);
    final Rect button = tester.getRect(find.byType(MyIconButton));
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    final Rect item = tester.getRect(find.text('Seven'));
    expect(item.top, greaterThanOrEqualTo(button.bottom));
    expect(item.left, greaterThanOrEqualTo(button.left));
  });
}
