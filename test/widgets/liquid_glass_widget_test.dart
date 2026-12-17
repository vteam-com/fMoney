import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

void main() {
  /// Pumps a [LiquidGlass] that [floatsOverContent] or not, and returns the backdrop filter layers painted.
  Future<List<BackdropFilterLayer>> pumpGlass(WidgetTester tester, {required bool floatsOverContent}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: LiquidGlass(
            radius: SizeForRadius.capsule,
            floatsOverContent: floatsOverContent,
            child: const SizedBox(width: 100, height: 40),
          ),
        ),
      ),
    );
    return tester.layers.whereType<BackdropFilterLayer>().toList();
  }

  testWidgets('glass on a plain background paints no backdrop filter', (WidgetTester tester) async {
    expect(await pumpGlass(tester, floatsOverContent: false), isEmpty);
  });

  testWidgets('glass that floats over content blurs what is behind it', (WidgetTester tester) async {
    expect(await pumpGlass(tester, floatsOverContent: true), hasLength(1));
  });
}
