import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/accounts/accounts_view.dart';
import 'package:money/views/panels/dialogs/reconcile_dialog.dart';
import 'package:money/views/panels/list/reconcile_bar_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/money_objects_view_test_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;
  late Account checking;
  late Transaction deposit;

  setUp(() async {
    resetTestData();
    services = createTestServices();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await services.preferenceController.init();
    services.preferenceController.selectedSidePanelTabId = SidePanelSubViewEnum.transactions;
    checking = createTestAccount()..isOpen = true;
    deposit = createTestTransaction(checking, 'Employer')..fieldStatus.value = TransactionStatus.none;
    deposit.fieldAmount.value.setAmount(20);
  });

  tearDown(() => disposeTestServices(services));

  /// The reconcile button the side panel header shows for an account that can be reconciled.
  Finder reconcileButton() => find.byTooltip(AppL10n.tr(AppTranslationKeys.reconcileWithStatement));

  /// Shows the accounts with [checking] selected, then starts reconciling it against a statement
  /// of 2024-05-31 with a balance of 20.
  Future<void> startReconcile(WidgetTester tester) async {
    await pumpTestApp(tester, services, const ViewAccounts());
    await tester.selectMoneyObject<ViewAccounts>(checking.uniqueId);

    await tester.tap(reconcileButton());
    await tester.pumpAndSettle();
    final Finder dialogInputs = find.descendant(
      of: find.byType(ReconcileDialog),
      matching: find.byType(CupertinoTextField),
    );
    await tester.enterText(dialogInputs.first, '2024-05-31');
    await tester.enterText(dialogInputs.last, '20');
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
  }

  /// Returns the reconcile bar under the side panel transactions of [checking], or null when the
  /// account is not being reconciled.
  ReconcileBar? reconcileBar(WidgetTester tester) {
    final Widget transactions = tester.getSidePanelSupport<ViewAccounts>().onTransactions!(
      selectedIds: <int>[checking.uniqueId],
      showAsNativeCurrency: true,
    );
    return transactions is Column ? transactions.children.whereType<ReconcileBar>().firstOrNull : null;
  }

  testWidgets('reconciling marks the cleared transactions reconciled and says how many', (WidgetTester tester) async {
    await startReconcile(tester);
    final ReconcileBar? bar = reconcileBar(tester);
    expect(bar, isNotNull);
    expect(bar!.session.account, same(checking));
    expect(reconcileButton(), findsNothing, reason: 'the account is already being reconciled');

    // What the status column does when the user clicks it
    deposit.mutateField(deposit.fieldStatus.name, TransactionStatus.cleared, false);
    bar.onFinish();
    await tester.pump();

    expect(deposit.fieldStatus.value, TransactionStatus.reconciled);
    expect(reconcileBar(tester), isNull);
    expect(
      find.text(
        AppL10n.tr(AppTranslationKeys.reconciledTransactionsCount, params: <String, String>{'count': '1'}),
      ),
      findsOneWidget,
    );
    await dismissSnackBars(tester);
  });

  testWidgets('finishing and going on asks for the next statement', (WidgetTester tester) async {
    createTestTransaction(checking, 'Employer', amount: 5, date: DateTime(2024, 6, 3));
    await startReconcile(tester);
    final ReconcileBar bar = reconcileBar(tester)!;
    bar.session.clearAll();

    bar.onFinishAndNext();
    await tester.pumpAndSettle();

    expect(deposit.fieldStatus.value, TransactionStatus.reconciled);
    expect(reconcileBar(tester), isNull);
    expect(
      find.descendant(of: find.byType(ReconcileDialog), matching: find.text('2024-06-30')),
      findsOneWidget,
    );
    await dismissSnackBars(tester);
  });

  testWidgets('while reconciling, the side panel lists only the transactions left to reconcile', (
    WidgetTester tester,
  ) async {
    createTestTransaction(checking, 'Landlord').fieldStatus.value = TransactionStatus.reconciled;
    final List<String> copied = recordClipboard(tester);
    await startReconcile(tester);

    await tester.tap(find.byKey(Constants.keyCopyListToClipboardHeaderSidePanel));
    await tester.pumpAndSettle();

    expect(copied.single, contains('Employer'));
    expect(copied.single, isNot(contains('Landlord')));
    await dismissSnackBars(tester);
  });

  testWidgets('cancelling a reconciliation leaves the transactions as they were', (WidgetTester tester) async {
    await startReconcile(tester);

    reconcileBar(tester)!.onCancel();
    await tester.pumpAndSettle();

    expect(reconcileBar(tester), isNull);
    expect(deposit.fieldStatus.value, TransactionStatus.none);
    expect(reconcileButton(), findsOneWidget);
  });
}
