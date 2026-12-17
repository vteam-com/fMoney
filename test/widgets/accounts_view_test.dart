import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/loan_payment_entity.dart';
import 'package:money/shared/domain/securities_collection.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/accounts/accounts_view.dart';
import 'package:money/views/panels/charts/breakdown_chart.dart';
import 'package:money/views/panels/layout/side_panel_header_widget.dart';
import 'package:money/views/panels/layout/side_panel_widget.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/components/grouped_row_widget.dart';
import 'package:money/widgets/components/label_and_value_widget.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/list/view_header_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/money_objects_view_test_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() async {
    resetTestData();
    services = createTestServices();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await services.preferenceController.init();
  });

  tearDown(() => disposeTestServices(services));

  /// Creates an open account named [name] of [type].
  Account openAccount(String name, [AccountType type = AccountType.checking]) => createTestAccount(name)
    ..fieldType.value = type
    ..isOpen = true;

  /// Creates a transaction of [amount] on [account] for the payee [payeeName], dated 2024-05-01.
  Transaction transactionOf(Account account, String payeeName, double amount) {
    final Transaction transaction = createTestTransaction(account, payeeName);
    transaction.fieldAmount.value.setAmount(amount);
    return transaction;
  }

  /// Shows the accounts with the side panel open on [tab], in a window tall enough for both.
  Future<void> pumpAccounts(WidgetTester tester, SidePanelSubViewEnum tab) async {
    services.preferenceController.selectedSidePanelTabId = tab;
    await pumpTestApp(
      tester,
      services,
      const ViewAccounts(),
      size: Size(testWindowSize.width, testWindowSize.height * 2),
    );
    services.preferenceController.sidePanelHeight = Constants.sidePanelHeightExpandedDefault;
    services.preferenceController.isSidePanelExpanded = true;
    await tester.pumpAndSettle();
  }

  /// Finds [matching] inside the side panel.
  Finder inSidePanel(Finder matching) => find.descendant(of: find.byType(SidePanel), matching: matching);

  /// Picks "Matching transaction" in the side panel's Jump-to menu.
  Future<void> jumpToMatchingTransaction(WidgetTester tester) async {
    await tester.tap(inSidePanel(find.byTooltip(AppL10n.tr(AppTranslationKeys.switchView))));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.matchingTransaction)));
    await tester.pumpAndSettle();
  }

  /// The transaction selected in the Transactions view, as a jump there left it.
  int selectedInTransactionsView() =>
      services.preferenceController.getInt(ViewId.viewTransactions.getViewPreferenceId(settingKeySelectedListItemId));

  testWidgets('flipping the closed-accounts choice relists the accounts while the view is shown', (
    WidgetTester tester,
  ) async {
    final Account checking = openAccount('Checking');
    final Account oldSavings = createTestAccount('Old savings')..isOpen = false;
    await pumpTestApp(tester, services, const ViewAccounts());
    expect(tester.listItems<ViewAccounts>(), <Account>[checking]);

    services.preferenceController.includeClosedAccounts = true;
    await tester.pumpAndSettle();
    expect(tester.listItems<ViewAccounts>(), unorderedEquals(<Account>[checking, oldSavings]));

    services.preferenceController.includeClosedAccounts = false;
    await tester.pumpAndSettle();
    expect(tester.listItems<ViewAccounts>(), <Account>[checking]);
  });

  testWidgets('hiding closed accounts while one is charted says no account is selected', (WidgetTester tester) async {
    final Account oldSavings = createTestAccount('Old savings')..isOpen = false;
    openAccount('Checking');
    services.preferenceController.includeClosedAccounts = true;
    await pumpAccounts(tester, SidePanelSubViewEnum.chart);
    await tester.selectMoneyObject<ViewAccounts>(oldSavings.uniqueId);

    services.preferenceController.includeClosedAccounts = false;
    await tester.pumpAndSettle();

    expect(inSidePanel(find.text(AppL10n.tr(AppTranslationKeys.noAccountSelected))), findsOneWidget);
  });

  testWidgets('saved column filters that cannot be read are dropped and the accounts all show', (
    WidgetTester tester,
  ) async {
    final Account checking = openAccount('Checking');
    await services.preferenceController.setString(
      ViewId.viewAccounts.getViewPreferenceId(settingKeyFiltersColumns),
      '{"filters": "not a list"',
    );

    await pumpTestApp(tester, services, const ViewAccounts());

    expect(tester.takeException(), isNull);
    expect(tester.listItems<ViewAccounts>(), <Account>[checking]);
  });

  testWidgets('a column filter offers the values of the accounts the text filter hides', (WidgetTester tester) async {
    final Account alpha = openAccount('Alpha');
    openAccount('Beta');
    await pumpTestApp(tester, services, const ViewAccounts());
    tester.widget<ViewHeader>(find.byType(ViewHeader)).onTextFilterChanged!('alp');
    await tester.pumpAndSettle();
    expect(tester.listItems<ViewAccounts>(), <Account>[alpha]);

    final AnyField nameColumn = tester.moneyObjectsList<ViewAccounts>().fieldDefinitions.firstWhere(
      (AnyField field) => field.name == alpha.fieldName.name,
    );
    tester.moneyObjectsList<ViewAccounts>().onColumnHeaderLongPress!(nameColumn);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(GroupedRow, 'Alpha'), findsOneWidget);
    expect(find.widgetWithText(GroupedRow, 'Beta'), findsOneWidget);
  });

  testWidgets('copying the side panel transactions with no account selected copies no rows', (
    WidgetTester tester,
  ) async {
    transactionOf(openAccount('Checking'), 'Employer', 20);
    final List<String> copied = recordClipboard(tester);
    await pumpAccounts(tester, SidePanelSubViewEnum.transactions);

    await tester.tap(find.byKey(Constants.keyCopyListToClipboardHeaderSidePanel));
    await tester.pumpAndSettle();

    expect(copied, hasLength(1));
    expect(copied.single, isNot(contains('Employer')));
    await dismissSnackBars(tester);
  });

  group('jump to the matching transaction', () {
    late Account checking;
    late Account savings;

    setUp(() {
      checking = openAccount('Checking');
      savings = openAccount('Savings', AccountType.savings);
    });

    /// Shows [checking]'s transactions and selects the one of [payeeName] in the side panel.
    Future<void> selectInSidePanel(WidgetTester tester, String payeeName) async {
      await pumpAccounts(tester, SidePanelSubViewEnum.transactions);
      await tester.selectMoneyObject<ViewAccounts>(checking.uniqueId);
      await tester.tap(inSidePanel(find.text(payeeName)));
      await tester.pumpAndSettle();
    }

    testWidgets('of a transfer opens its other leg', (WidgetTester tester) async {
      final Transaction sent = transactionOf(checking, 'Bank', -50);
      Data().makeTransferLinkage(transactionSource: sent, destinationAccount: savings);
      final Transaction received = sent.instanceOfTransfer!.relatedTransaction!;
      await selectInSidePanel(tester, sent.getPayeeOrTransferCaption());

      await jumpToMatchingTransaction(tester);

      expect(services.navigationController.currentView, ViewId.viewTransactions);
      expect(selectedInTransactionsView(), received.uniqueId);
    });

    testWidgets('of a lone transaction opens its likely transfer counterpart', (WidgetTester tester) async {
      transactionOf(checking, 'Bank', -75);
      final Transaction deposit = transactionOf(savings, 'Deposit', 75);
      await selectInSidePanel(tester, 'Bank');

      await jumpToMatchingTransaction(tester);

      expect(services.navigationController.currentView, ViewId.viewTransactions);
      expect(selectedInTransactionsView(), deposit.uniqueId);
    });

    testWidgets('without a counterpart warns and stays on the accounts', (WidgetTester tester) async {
      transactionOf(checking, 'Grocer', -12);
      await selectInSidePanel(tester, 'Grocer');

      await jumpToMatchingTransaction(tester);

      expect(services.navigationController.currentView, isNot(ViewId.viewTransactions));
      expect(find.text(AppL10n.tr(AppTranslationKeys.noMatchingTransactions)), findsOneWidget);
      await dismissSnackBars(tester);
    });
  });

  group('investment account holdings', () {
    late Account brokerage;

    /// Records a purchase of [units] shares of [symbol] priced [price] in the brokerage account.
    void buy(String symbol, double units, double price) {
      final Security security = Data().securities.getOrCreate(symbol)..fieldPrice.value.setAmount(price);
      final Transaction transaction = createTestTransaction(brokerage, 'Broker');
      Data().investments.appendMoneyObject(
        Investment(
          id: transaction.uniqueId,
          security: security.uniqueId,
          unitPrice: price,
          units: units,
          investmentType: InvestmentType.buy.index,
          tradeType: InvestmentTradeType.buy.index,
          data: Data(),
        ),
      );
    }

    /// The card showing the holding of [symbol].
    Finder holdingCard(String symbol) => find.ancestor(of: find.text(symbol), matching: find.byType(SectionCard));

    /// Picks the menu entry [labelKey] on the card of [symbol].
    Future<void> pickOnCard(WidgetTester tester, String symbol, String labelKey) async {
      final Finder menu = find.descendant(
        of: holdingCard(symbol),
        matching: find.byTooltip(AppL10n.tr(AppTranslationKeys.switchView)),
      );
      await tester.ensureVisible(menu);
      await tester.pumpAndSettle();
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppL10n.tr(labelKey)));
      await tester.pumpAndSettle();
    }

    setUp(() {
      brokerage = openAccount('Brokerage', AccountType.investment);
    });

    testWidgets('show the cash summary, then one card per symbol from the largest value down', (
      WidgetTester tester,
    ) async {
      buy('SMALL', 1, 10);
      buy('LARGE', 10, 30);
      Data().investments.onAllDataLoaded();
      await pumpAccounts(tester, SidePanelSubViewEnum.details);
      await tester.selectMoneyObject<ViewAccounts>(brokerage.uniqueId);

      final String cash = AppL10n.tr(AppTranslationKeys.cash);
      final List<SectionCard> cards = tester.widgetList<SectionCard>(inSidePanel(find.byType(SectionCard))).toList();
      final int summary = cards.indexWhere(
        (SectionCard card) => card.children.any((Widget row) => row is LabelAndValue && row.caption == cash),
      );
      expect(summary, isNot(-1));
      expect(cards.skip(summary + 1).map((SectionCard card) => card.title), <String>['LARGE', 'SMALL']);
    });

    testWidgets('sum the cash, investments and value in the account\'s own currency', (WidgetTester tester) async {
      brokerage.fieldCurrency.value = 'EUR';
      buy('ACME', 4, 25);
      Data().investments.onAllDataLoaded();
      await pumpAccounts(tester, SidePanelSubViewEnum.details);
      await tester.selectMoneyObject<ViewAccounts>(brokerage.uniqueId);

      // the summary card: the one without a title, after the account's own card
      final SectionCard summary = tester
          .widgetList<SectionCard>(inSidePanel(find.byType(SectionCard)))
          .lastWhere((SectionCard card) => card.title == null);
      final Map<String, String> currencyByCaption = <String, String>{
        for (final Widget row in summary.children)
          if (row is LabelAndValue) row.caption: row.currencyIso4217,
      };
      for (final String key in <String>[
        AppTranslationKeys.cash,
        AppTranslationKeys.investments,
        AppTranslationKeys.value,
      ]) {
        expect(currencyByCaption[AppL10n.tr(key)], 'EUR', reason: key);
      }
    });

    testWidgets('offer to refresh the price and to close the position', (WidgetTester tester) async {
      buy('ACME', 4, 25);
      Data().investments.onAllDataLoaded();
      await pumpAccounts(tester, SidePanelSubViewEnum.details);
      await tester.selectMoneyObject<ViewAccounts>(brokerage.uniqueId);

      // Without a stock service key, refreshing the price asks nothing of the network and changes nothing.
      await pickOnCard(tester, 'ACME', AppTranslationKeys.getLatestPrice);
      expect(tester.takeException(), isNull);

      await pickOnCard(tester, 'ACME', AppTranslationKeys.addInvestment);
      expect(find.text(AppL10n.tr(AppTranslationKeys.closePosition)), findsWidgets);
    });

    testWidgets('are not shown for an investment account holding nothing', (WidgetTester tester) async {
      await pumpAccounts(tester, SidePanelSubViewEnum.details);
      await tester.selectMoneyObject<ViewAccounts>(brokerage.uniqueId);

      expect(inSidePanel(find.text(AppL10n.tr(AppTranslationKeys.cash))), findsNothing);
    });
  });

  group('chart in the default currency', () {
    testWidgets('of one account breaks its transactions down and charts its yearly balances in order', (
      WidgetTester tester,
    ) async {
      final Account checking = openAccount('Checking');
      transactionOf(checking, 'Employer', 40);
      transactionOf(checking, 'Employer', 10).fieldDateTime.value = DateTime(2023, 5, 1);
      Data().accounts.onAllDataLoaded();
      await pumpTestApp(tester, services, const ViewAccounts());

      final BreakdownChart chart = tester.getSidePanelSupport<ViewAccounts>().onChart!(
        selectedIds: <int>[checking.uniqueId],
        showAsNativeCurrency: false,
      ) as BreakdownChart;

      expect(chart.currency, Constants.defaultCurrency);
      expect(chart.list.map((PairXYY pair) => pair.yValue1), <double>[50]);
      expect((chart.barChart! as Chart).list.map((PairXYY pair) => pair.xText), <String>['2023', '2024']);
    });

    testWidgets('of several accounts compares their balances', (WidgetTester tester) async {
      final Account checking = openAccount('Checking')..balance = 300;
      final Account savings = openAccount('Savings', AccountType.savings)..balance = 100;
      await pumpTestApp(tester, services, const ViewAccounts());

      final BreakdownChart chart = tester.getSidePanelSupport<ViewAccounts>().onChart!(
        selectedIds: <int>[checking.uniqueId, savings.uniqueId],
        showAsNativeCurrency: false,
      ) as BreakdownChart;

      expect(chart.list.map((PairXYY pair) => pair.xText), <String>['Checking', 'Savings']);
    });
  });

  testWidgets('a foreign currency account offers its own currency and the default one', (WidgetTester tester) async {
    final Account euros = openAccount('Euros')..fieldCurrency.value = 'EUR';
    await pumpAccounts(tester, SidePanelSubViewEnum.chart);
    await tester.selectMoneyObject<ViewAccounts>(euros.uniqueId);

    expect(
      tester.widget<SidePanelHeader>(find.byType(SidePanelHeader)).currencyChoices,
      <String>['EUR', Constants.defaultCurrency],
    );
  });

  testWidgets('the side panel add button opens the transactions import', (WidgetTester tester) async {
    openAccount('Checking');
    await pumpAccounts(tester, SidePanelSubViewEnum.transactions);

    await tester.tap(inSidePanel(find.byKey(Constants.keyButtonAddTransactions)));
    await tester.pumpAndSettle();

    expect(find.text(AppL10n.tr(AppTranslationKeys.importTransactions)), findsOneWidget);
  });

  testWidgets('long-pressing a loan payment opens it', (WidgetTester tester) async {
    final Account mortgage = openAccount('Mortgage', AccountType.loan);
    Data().loanPayments.appendNewMoneyObject(
      LoanPayment(
        id: -1,
        accountId: mortgage.uniqueId,
        date: DateTime(2024, 3, 1),
        memo: 'March payment',
        principal: 100,
        interest: 5,
        data: Data(),
      ),
      fireNotification: false,
    );
    await pumpAccounts(tester, SidePanelSubViewEnum.transactions);
    await tester.selectMoneyObject<ViewAccounts>(mortgage.uniqueId);

    // The memo shows twice in its row: in the Memo column and at the start of the Reference column.
    await tester.longPress(inSidePanel(find.text('March payment')).first);
    await tester.pumpAndSettle();

    expect(tester.widget<MyAlertDialog>(find.byType(MyAlertDialog)).title, AppL10n.tr(AppTranslationKeys.loanPayment));
  });
}
