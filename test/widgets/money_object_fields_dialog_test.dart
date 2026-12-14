import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/dialogs/mutate_money_object_dialog.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/accounts/accounts_view.dart';
import 'package:money/views/home/transfers/transfers_view.dart';
import 'package:money/widgets/pure/my_switch_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/money_objects_view_test_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    resetTestData();
    services = createTestServices();
    await services.preferenceController.init();
  });

  tearDown(() => disposeTestServices(services));

  /// Creates an open checking account named [name].
  Account openAccount([String name = 'Checking']) => createTestAccount(name)
    ..fieldType.value = AccountType.checking
    ..isOpen = true;

  testWidgets('editing an account, flipping "Account is open" closes it once applied', (WidgetTester tester) async {
    final Account account = openAccount();
    await pumpTestApp(tester, services, const ViewAccounts());
    await tester.selectMoneyObject<ViewAccounts>(account.uniqueId);

    await tester.tap(find.byKey(Constants.keyEditSelectedItems).first);
    await tester.pumpAndSettle();
    expect(find.text(AppL10n.tr(AppTranslationKeys.fieldAccountIsOpen)), findsWidgets);
    await tester.ensureVisible(find.byType(MySwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MySwitch));
    await tester.pumpAndSettle();
    expect(account.isOpen, isFalse, reason: 'the switch edits the account as it flips');

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
    await tester.pumpAndSettle();
    expect(find.byType(DialogMutateMoneyObject), findsNothing);
    expect(account.isClosed(), isTrue);
  });

  testWidgets('the account edit dialog fits a phone-wide window', (WidgetTester tester) async {
    final Account account = openAccount();
    await pumpTestApp(tester, services, const SizedBox());
    tester.view.physicalSize = const Size(360, 700);
    await tester.pumpAndSettle();

    myShowDialogAndActionsForMoneyObjects(
      title: AppL10n.tr(AppTranslationKeys.account),
      moneyObjects: <Account>[account],
    );
    await tester.pumpAndSettle();

    expect(find.byType(MySwitch), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deleting a transfer, which has no fields of its own, says so in the confirmation', (
    WidgetTester tester,
  ) async {
    final Account checking = openAccount();
    final Account savings = openAccount('Savings');
    final Transaction sent = createTestTransaction(checking, 'Bank')..fieldAmount.value.setAmount(-50);
    final Transaction received = createTestTransaction(savings, 'Bank')..fieldAmount.value.setAmount(50);
    sent.fieldTransfer.value = received.uniqueId;
    received.fieldTransfer.value = sent.uniqueId;
    await pumpTestApp(tester, services, const ViewTransfers());
    final Transfer transfer = tester.listItems<ViewTransfers>().cast<Transfer>().single;
    await tester.selectMoneyObject<ViewTransfers>(transfer.uniqueId);

    await tester.tap(find.byKey(Constants.keyDeleteSelectedItems).first);
    await tester.pumpAndSettle();

    expect(
      find.text(
        AppL10n.tr(AppTranslationKeys.noFieldsFoundForItem, params: <String, String>{'item': transfer.toString()}),
      ),
      findsOneWidget,
    );
  });
}
