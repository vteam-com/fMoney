import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/form_field_switch_widget.dart';
import 'package:money/widgets/pure/my_switch_widget.dart';

void main() {
  testWidgets('flipping the switch shows and saves the new value', (WidgetTester tester) async {
    bool? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SwitchFormField(
            title: 'Closed',
            initialValue: false,
            isReadOnly: false,
            validator: (bool? _) => null,
            onSaved: (bool? value) => saved = value,
          ),
        ),
      ),
    );
    expect(tester.widget<MySwitch>(find.byType(MySwitch)).value, isFalse);

    await tester.tap(find.byType(MySwitch));
    await tester.pumpAndSettle();

    expect(saved, isTrue);
    expect(tester.widget<MySwitch>(find.byType(MySwitch)).value, isTrue);
  });
}
