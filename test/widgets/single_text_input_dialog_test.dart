import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/dialogs/single_text_input_dialog.dart';

void main() {
  for (final Size size in <Size>[const Size(360, 800), const Size(1200, 800)]) {
    group('at ${size.width.toInt()} wide', () {
      /// Opens the dialog seeded with 'abc', recording what it hands to its callbacks in [continued] and [cancels].
      Future<void> open(WidgetTester tester, List<String> continued, List<int> cancels) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(const MaterialApp(home: Scaffold()));
        showTextInputDialog(
          context: tester.element(find.byType(Scaffold)),
          title: 'Key',
          subTitle: 'Paste the key',
          initialValue: 'abc',
          onContinue: continued.add,
          onCancel: () => cancels.add(1),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      testWidgets('continue hands over the typed text', (WidgetTester tester) async {
        final List<String> continued = <String>[];
        final List<int> cancels = <int>[];
        await open(tester, continued, cancels);

        await tester.enterText(find.byKey(const Key('key_single_input_dialog')), 'xyz');
        await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.continueLabel)));
        await tester.pumpAndSettle();

        expect(continued, <String>['xyz']);
        expect(cancels, isEmpty);
      });

      testWidgets('cancel runs the cancel callback only', (WidgetTester tester) async {
        final List<String> continued = <String>[];
        final List<int> cancels = <int>[];
        await open(tester, continued, cancels);

        await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
        await tester.pumpAndSettle();

        expect(continued, isEmpty);
        expect(cancels, <int>[1]);
      });
    });
  }
}
