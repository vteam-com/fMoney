import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/index_letter_widget.dart';
import 'package:money/widgets/list/list_jump_bar_widget.dart';
import 'package:money/widgets/pickers/letter_picker_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// The color the letter [text] is painted in.
Color? _color(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style?.color;

void main() {
  testWidgets('a letter is plain accent text, dimmed without a target, on the accent tint when selected', (
    WidgetTester tester,
  ) async {
    final List<String> taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              SizedBox(
                height: 20,
                child: IndexLetter(letter: 'A', onTap: () => taps.add('A')),
              ),
              const SizedBox(height: 20, child: IndexLetter(letter: 'B', onTap: null)),
              SizedBox(
                height: 20,
                child: IndexLetter(letter: 'C', onTap: () => taps.add('C'), isSelected: true),
              ),
            ],
          ),
        ),
      ),
    );
    final ColorScheme colors = Theme.of(tester.element(find.text('A'))).colorScheme;

    expect(_color(tester, 'A'), colors.primary);
    expect(_color(tester, 'B'), colors.onSurface.withValues(alpha: 0.3));
    expect(_color(tester, 'C'), colors.onSurface);
    final DecoratedBox tint = tester.widget<DecoratedBox>(
      find.ancestor(of: find.text('C'), matching: find.byType(DecoratedBox)).first,
    );
    expect((tint.decoration as ShapeDecoration).color, colors.primary.withValues(alpha: accentGlassTintAlpha));
    await tester.tap(find.text('A'));
    await tester.tap(find.text('B'), warnIfMissed: false);
    await tester.tap(find.text('C'));
    expect(taps, <String>['A', 'C']);
  });

  testWidgets('the picker letters and the jump bar are made of the same letters', (WidgetTester tester) async {
    final List<String> picked = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: <Widget>[
              PickerLetters(options: const <String>['Apple', 'Bean'], selected: 'B', onSelected: picked.add),
              SizedBox(
                height: 600,
                child: ListJumpBar(firstIndexByLetter: const <String, int>{'A': 0}, onJump: (int _) {}),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.descendant(of: find.byType(PickerLetters), matching: find.byType(IndexLetter)), findsNWidgets(2));
    expect(find.descendant(of: find.byType(ListJumpBar), matching: find.byType(IndexLetter)), findsNWidgets(26));
    // tapping the selected letter clears the filter, another one picks it
    await tester.tap(find.descendant(of: find.byType(PickerLetters), matching: find.text('B')));
    await tester.tap(find.descendant(of: find.byType(PickerLetters), matching: find.text('A')));
    expect(picked, <String>['', 'A']);
  });
}
