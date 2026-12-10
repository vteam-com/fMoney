import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  test('each color state maps to its own theme color', () {
    expect(
      <ColorState, Color>{
        for (final ColorState state in ColorState.values) state: testMoneyTheme.getColorForState(state),
      },
      <ColorState, Color>{
        ColorState.success: Colors.green,
        ColorState.warning: Colors.amber,
        ColorState.error: Colors.red,
        ColorState.disabled: Colors.grey,
        ColorState.quantityPositive: Colors.blue,
        ColorState.quantityNegative: Colors.orange,
        ColorState.info: Colors.cyan,
      },
    );
  });

  test('copyWith replaces only the colors it is given', () {
    final MoneyThemeData copy = testMoneyTheme.copyWith(error: Colors.pink, info: Colors.teal);
    expect(copy.error, Colors.pink);
    expect(copy.info, Colors.teal);
    expect(copy.success, Colors.green);
    expect(copy.warning, Colors.amber);
    expect(copy.disabled, Colors.grey);
    expect(copy.quantityPositive, Colors.blue);
    expect(copy.quantityNegative, Colors.orange);

    final MoneyThemeData same = testMoneyTheme.copyWith();
    expect(same.getColorForState(ColorState.error), Colors.red);
  });
}
