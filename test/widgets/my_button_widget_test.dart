import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/state/theme_controller.dart';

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

/// Returns the tint of the one [LiquidGlass] the button draws.
Color? _glassTint(WidgetTester tester) => tester.widget<LiquidGlass>(find.byType(LiquidGlass)).tint;

/// The contrast ratio between [a] and [b], as WCAG defines it.
double _contrast(Color a, Color b) {
  final double lighter = a.computeLuminance() > b.computeLuminance() ? a.computeLuminance() : b.computeLuminance();
  final double darker = a.computeLuminance() > b.computeLuminance() ? b.computeLuminance() : a.computeLuminance();
  return (lighter + 0.05) / (darker + 0.05);
}

/// The accent the buttons use: the theme's primary color.
Color _accent(WidgetTester tester) => CupertinoTheme.of(tester.element(find.byType(CupertinoButton))).primaryColor;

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

  testWidgets('a primary button is glass tinted with the accent, like the other buttons\' glass', (
    WidgetTester tester,
  ) async {
    int presses = 0;
    await _pumpButton(tester, MyButton(text: 'New File', onPressed: () => presses++, isPrimary: true));

    expect(_background(tester), isNull);
    expect(_glassTint(tester), _accent(tester).withValues(alpha: 0.3));
    await tester.tap(find.text('New File'));
    expect(presses, 1);
  });

  testWidgets('a disabled primary button is fainter glass', (WidgetTester tester) async {
    await _pumpButton(tester, const MyButton(text: 'New File', onPressed: null, isPrimary: true));

    expect(_glassTint(tester), _accent(tester).withValues(alpha: 0.12));
    final CupertinoButton button = tester.widget<CupertinoButton>(find.byType(CupertinoButton));
    expect(button.enabled, isFalse);
    // dimmed by the button itself, like the other disabled buttons
    expect(button.foregroundColor, isNull);
  });

  testWidgets('a destructive primary button is glass tinted red', (WidgetTester tester) async {
    await _pumpButton(tester, MyButton(text: 'Delete', onPressed: () {}, isPrimary: true, isDestructive: true));

    final Color red = CupertinoDynamicColor.resolve(
      CupertinoColors.destructiveRed,
      tester.element(find.byType(CupertinoButton)),
    );
    expect(_glassTint(tester), red.withValues(alpha: 0.3));
  });

  testWidgets('in a glass group, a primary button is a filled capsule sharing the group\'s glass', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GlassGroup(
              children: <Widget>[MyButton(text: 'Save', onPressed: () {}, isPrimary: true)],
            ),
          ),
        ),
      ),
    );

    // only the group's glass: the button adds none of its own
    expect(find.byType(LiquidGlass), findsOneWidget);
  });

  testWidgets('on a glass dialog, buttons keep their own glass', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: LiquidGlass(
              radius: 20,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MyButton(text: 'Cancel', onPressed: () {}),
                  MyButton(text: 'Delete', onPressed: () {}, isDestructive: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // the dialog's glass and one for each button
    expect(find.byType(LiquidGlass), findsNWidgets(3));
  });

  testWidgets('a primary button\'s caption reads at 4.5:1 on its glass, with every theme color and brightness', (
    WidgetTester tester,
  ) async {
    // the top of tinted glass's sheen (liquid_glass_widget.dart), where the glass is lightest
    const double sheenTop = 0.12;
    for (int colorIndex = 0; ; colorIndex++) {
      final ThemeController themes = ThemeController()..colorSelected = colorIndex;
      for (final ThemeData theme in <ThemeData>[themes.themeDataLight, themes.themeDataDark]) {
        for (final bool isDestructive in <bool>[false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Center(
                child: MyButton(text: 'Go', onPressed: () {}, isPrimary: true, isDestructive: isDestructive),
              ),
            ),
          );
          // MaterialApp animates from the previous theme
          await tester.pumpAndSettle();
          // the shell the buttons sit on (app_scaffold_widget.dart)
          final Color shell = theme.appBarTheme.backgroundColor!;
          final Color glass = Color.alphaBlend(
            CupertinoColors.white.withValues(alpha: sheenTop),
            Color.alphaBlend(_glassTint(tester)!, shell),
          );
          final Color caption = tester.widget<CupertinoButton>(find.byType(CupertinoButton)).foregroundColor!;
          expect(
            _contrast(caption, glass),
            greaterThanOrEqualTo(4.5),
            reason: 'theme color $colorIndex, ${theme.brightness}, destructive: $isDestructive',
          );
        }
      }
      // past the last theme color, the controller falls back to the default one
      if (themes.colorSelected != colorIndex) {
        break;
      }
    }
  });

  test('a button cannot be both primary and plain', () {
    expect(() => MyButton(text: 'x', onPressed: () {}, isPrimary: true, isPlain: true), throwsAssertionError);
  });

  testWidgets('a selection is the accent when on and plain when off, and screen readers hear which', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await _pumpButton(tester, MyButton(text: 'On', onPressed: () {}, isSelected: true));

    expect(_glassTint(tester), _accent(tester).withValues(alpha: 0.3));
    expect(tester.getSemantics(find.text('On')), isSemantics(isSelected: true));

    await _pumpButton(tester, MyButton(text: 'Off', onPressed: () {}, isSelected: false));

    expect(find.byType(LiquidGlass), findsNothing);
    expect(_background(tester), isNull);
    expect(tester.getSemantics(find.text('Off')), isSemantics(isSelected: false));
    semantics.dispose();
  });
}
