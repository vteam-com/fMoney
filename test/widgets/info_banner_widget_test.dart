import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/info_banner_widget.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

/// Pumps [banner] in a minimal app.
Future<void> _pumpBanner(WidgetTester tester, InfoBanner banner) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: banner)));
}

/// Checks that the banner shows [message] with [icon], all in the theme color for [state].
void _expectBanner(WidgetTester tester, String message, IconData icon, ColorState state) {
  final Color expected = tester.element(find.byType(InfoBanner)).colorTheme.getColorForState(state);

  expect(find.text(message), findsOneWidget);
  expect(tester.widget<Icon>(find.byIcon(icon)).color, expected);
  expect(tester.widget<Text>(find.text(message)).style!.color, expected);
  final BoxDecoration decoration =
      tester
              .widget<Container>(find.descendant(of: find.byType(InfoBanner), matching: find.byType(Container)).first)
              .decoration!
          as BoxDecoration;
  expect((decoration.border! as Border).top.color, expected);
}

void main() {
  testWidgets('error banner shows the message with the error icon and color', (WidgetTester tester) async {
    await _pumpBanner(tester, InfoBanner.error('Broken'));
    _expectBanner(tester, 'Broken', CupertinoIcons.exclamationmark_circle_fill, ColorState.error);
  });

  testWidgets('success banner shows the message with the success icon and color', (WidgetTester tester) async {
    await _pumpBanner(tester, InfoBanner.success('Done'));
    _expectBanner(tester, 'Done', CupertinoIcons.checkmark_circle_fill, ColorState.success);
  });

  testWidgets('warning banner shows the message with the warning icon and color', (WidgetTester tester) async {
    await _pumpBanner(tester, InfoBanner.warning('Careful'));
    _expectBanner(tester, 'Careful', CupertinoIcons.exclamationmark_triangle_fill, ColorState.warning);
  });
}
