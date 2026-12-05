import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/label_and_value_widget.dart';
import 'package:money/widgets/pure/quantity_widget.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

/// Pumps [widget] in a minimal app.
Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: widget)));
}

void main() {
  testWidgets('shows the caption and the colored amount without a currency', (WidgetTester tester) async {
    await _pump(tester, const LabelAndValue.amount(caption: 'Balance', amount: -12.5, currencyIso4217: 'EUR'));

    expect(find.text('Balance'), findsOneWidget);
    final WidgetFromData amount = tester.widget<WidgetFromData>(find.byType(WidgetFromData));
    expect(amount.amountModel.asDouble(), -12.5);
    expect(amount.amountModel.iso4217, 'EUR');
    expect(amount.amountModel.showCurrency, isFalse);
    expect(amount.amountModel.autoColor, isTrue);
    expect(find.byType(GestureDetector), findsNothing, reason: 'a caption without a callback is not tappable');
  });

  testWidgets('the caption uses the small or regular body style', (WidgetTester tester) async {
    await _pump(tester, const LabelAndValue.amount(caption: 'Small', amount: 1, small: true));
    final TextTheme textTheme = Theme.of(tester.element(find.text('Small'))).textTheme;
    expect(tester.widget<Text>(find.text('Small')).style, textTheme.bodySmall);

    await _pump(tester, const LabelAndValue.amount(caption: 'Regular', amount: 1));
    expect(tester.widget<Text>(find.text('Regular')).style, textTheme.bodyMedium);
  });

  testWidgets('a caption with a callback is clickable and reports taps', (WidgetTester tester) async {
    int taps = 0;
    await _pump(tester, LabelAndValue.amount(caption: 'Open', amount: 3, small: true, onCaptionTap: () => taps++));

    final MouseRegion region = tester.widget<MouseRegion>(
      find.ancestor(of: find.text('Open'), matching: find.byType(MouseRegion)).first,
    );
    expect(region.cursor, SystemMouseCursors.click);
    expect(
      tester.widget<Text>(find.text('Open')).style,
      Theme.of(tester.element(find.text('Open'))).textTheme.bodySmall,
    );

    await tester.tap(find.text('Open'));
    expect(taps, 1);
  });

  testWidgets('quantity shows a quantity, not an amount', (WidgetTester tester) async {
    await _pump(tester, const LabelAndValue.quantity(caption: 'Shares', quantity: 12));

    expect(find.text('Shares'), findsOneWidget);
    expect(find.byType(QuantityWidget), findsOneWidget);
    expect(find.byType(WidgetFromData), findsNothing);
  });
}
