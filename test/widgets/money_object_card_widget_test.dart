import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/shared/presentation/widgets/money_object_card_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/name_value_flow_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('the card actions are the shared keyed buttons, with tooltips', (WidgetTester tester) async {
    final Account account = createTestAccount();
    // an id no other field shows, to tell that the card leaves it out
    account.uniqueId = 4242;
    final List<String> calls = <String>[];
    final List<String> copied = recordClipboard(tester);

    await pumpTestApp(
      tester,
      services,
      // Scrolls, as in the side panel: an account has more rows than the test window is tall.
      SingleChildScrollView(
        child: MoneyObjectCard<Account>(
          title: 'Account',
          moneyObject: account,
          onMergeWith: (BuildContext _, DataObject? _) => calls.add('merge'),
          onEdit: (BuildContext _, List<DataObject> _) => calls.add('edit'),
          onDelete: (BuildContext _, List<DataObject> _) => calls.add('delete'),
        ),
      ),
    );

    for (final Key key in <Key>[
      Constants.keyMergeButton,
      Constants.keyEditSelectedItems,
      Constants.keyDeleteSelectedItems,
    ]) {
      expect(tester.widget<MyIconButton>(find.byKey(key)).tooltip, isNotEmpty);
      await tester.tap(find.byKey(key));
    }
    expect(calls, <String>['merge', 'edit', 'delete']);

    final Finder copyButton = find.byKey(const Key('key_copy_money_object_card'));
    expect(tester.widget<MyIconButton>(copyButton).tooltip, AppL10n.tr(AppTranslationKeys.copyToClipboard));
    await tester.tap(copyButton);
    await tester.pump();
    expect(copied.single, account.getPersistableJSon().toString());
    // the id is for finding the record in the data file: copied, never shown
    expect(copied.single, contains('4242'));
    expect(find.textContaining('4242'), findsNothing);
    await dismissSnackBars(tester);
  });

  testWidgets('the fields paint no fill of their own and flow to fill the width, wide or narrow', (
    WidgetTester tester,
  ) async {
    final Account account = createTestAccount();
    final List<String> labels = account
        .getFieldDefinitionsForPanel()
        .map((AnyField field) => field.label)
        .take(2)
        .toList();

    for (final double width in <double>[360, 1100]) {
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: SingleChildScrollView(
              child: MoneyObjectCard<Account>(title: 'Account', moneyObject: account),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull, reason: 'no overflow at $width');
      expect(
        find.descendant(of: find.byType(MoneyObjectCard<Account>), matching: find.byType(Card)),
        findsNothing,
        reason: 'the host background shows through',
      );
      final double firstTop = tester.getTopLeft(find.text(labels.first)).dy;
      final double secondTop = tester.getTopLeft(find.text(labels.last)).dy;
      if (width < 2 * NameValueFlow.minColumnWidth) {
        expect(secondTop, greaterThan(firstTop), reason: 'one column at $width');
      } else {
        expect(secondTop, firstTop, reason: 'side by side at $width');
      }
    }
  });
}
