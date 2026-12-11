import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/state/theme_controller.dart';

void main() {
  tearDown(() => ThemeController.instance = null);

  test('the themes are built once, so the app does not animate to an identical theme', () {
    final ThemeController controller = ThemeController();

    expect(identical(controller.themeDataLight, controller.themeDataLight), isTrue);
    expect(identical(controller.themeDataDark, controller.themeDataDark), isTrue);
  });

  test('picking another theme color builds new themes in that color', () {
    final ThemeController controller = ThemeController()..colorSelected = 0;
    final int before = controller.themeDataLight.colorScheme.primary.toARGB32();

    controller.colorSelected = 1;

    expect(controller.themeDataLight.colorScheme.primary.toARGB32(), isNot(before));
    expect(controller.themeDataDark.brightness, Brightness.dark);
  });
}
