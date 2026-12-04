import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/views/panels/charts/trend_tooltip_entry_model.dart';
import 'package:money/views/panels/charts/trend_tooltip_widget.dart';

void main() {
  testWidgets('each tooltip row has a rounded key square in its bar color', (WidgetTester tester) async {
    const Color incomeColor = Color(0x7800FF00);
    const Color profitColor = Color(0xFF2196F3);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TrendTooltipWidget(
            title: '2012',
            entries: <TrendTooltipEntry>[
              TrendTooltipEntry(color: incomeColor, label: 'Income', value: r'$741K'),
              TrendTooltipEntry(color: profitColor, label: 'Profit', value: r'$513K'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('2012'), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    expect(find.text(r'$513K'), findsOneWidget);

    final List<Color?> swatchColors = tester
        .widgetList<Container>(find.byType(Container))
        .map((Container container) => container.decoration)
        .whereType<BoxDecoration>()
        .where((BoxDecoration decoration) => decoration.borderRadius != null)
        .map((BoxDecoration decoration) => decoration.color)
        .toList();
    expect(swatchColors, <Color>[incomeColor, profitColor]);
  });
}
