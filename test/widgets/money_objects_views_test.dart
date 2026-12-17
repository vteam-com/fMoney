import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/dividend_model.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/rental_unit_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/stock_split_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/accounts/accounts_view.dart';
import 'package:money/views/home/categories/categories_view.dart';
import 'package:money/views/home/events/events_view.dart';
import 'package:money/views/home/investments/investments_view.dart';
import 'package:money/views/home/payees/payees_view.dart';
import 'package:money/views/home/rentals/rentals_view.dart';
import 'package:money/views/home/stocks/stocks_view.dart';
import 'package:money/views/home/transactions/transactions_view.dart';
import 'package:money/views/panels/charts/breakdown_chart.dart';
import 'package:money/views/panels/layout/side_panel_header_widget.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/views/panels/layout/side_panel_widget.dart';
import 'package:money/widgets/charts/my_line_chart.dart';
import 'package:money/widgets/components/label_and_value_widget.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/list/adaptive_columns_or_rows_list_widget.dart';
import 'package:money/widgets/list/list_item.dart';
import 'package:money/widgets/list/list_view.dart';
import 'package:money/widgets/list/view_header_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/money_objects_view_test_helper.dart';
import '../helpers/test_fixtures_helper.dart';

/// Enough securities for the stocks list to scroll.
const int _scrollingSecurityCount = 60;

/// Returns the scroll position of the stocks view's main list.
ScrollPosition _stocksListPosition(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.descendant(of: find.byType(ViewStocks), matching: find.byType(MyListView<DataObject>)),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

/// Returns the title of the dialog editing a new item of the kind named by [itemKey].
String _newItemTitle(String itemKey) =>
    AppL10n.tr(AppTranslationKeys.newItemLabel, params: <String, String>{'item': AppL10n.tr(itemKey)});

/// Returns the message of an empty details box titled by [titleKey].
String _noItems(String titleKey) =>
    AppL10n.tr(AppTranslationKeys.emptyListMessage, params: <String, String>{'items': AppL10n.tr(titleKey)});

void main() {
  late AppServices services;

  setUp(() async {
    resetTestData();
    services = createTestServices();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await services.preferenceController.init();
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('the events view keeps its own preferences', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const ViewEvents());
    tester.widget<ViewHeader>(find.byType(ViewHeader)).onTextFilterChanged!('holiday');
    await tester.pumpAndSettle();
    expect(
      services.preferenceController.getString(ViewId.viewEvents.getViewPreferenceId(settingKeyFilterText)),
      'holiday',
    );
    expect(
      services.preferenceController.getString(ViewId.viewRentals.getViewPreferenceId(settingKeyFilterText)),
      isEmpty,
    );
  });

  testWidgets('the side panel transactions tab asks for a selection instead of failing', (WidgetTester tester) async {
    Data().rentBuildings.appendNewMoneyObject(RentBuilding()..fieldName.value = 'Duplex', fireNotification: false);
    await pumpTestApp(tester, services, const ViewRentals());
    final Widget tab = tester.getSidePanelSupport<ViewRentals>().onTransactions!(
      selectedIds: <int>[],
      showAsNativeCurrency: true,
    );
    expect(tab, isA<CenterMessage>());
  });

  testWidgets('the side panel transactions list remembers the row selected and the sort, per view', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    createTestTransaction(checking, 'Grocer').fieldMemo.value = 'second';
    final Transaction first = createTestTransaction(checking, 'Grocer')..fieldMemo.value = 'first';
    final Payee grocer = Data().payees.getByName('Grocer')!;
    await pumpTestApp(tester, services, const ViewPayees());
    await tester.selectMoneyObject<ViewPayees>(grocer.uniqueId);

    final SidePanelSupport sidePanelSupport = tester.getSidePanelSupport<ViewPayees>();

    await pumpTestApp(
      tester,
      services,
      sidePanelSupport.onTransactions!(selectedIds: <int>[grocer.uniqueId], showAsNativeCurrency: true),
    );
    expect(find.text(grocer.fieldName.value), findsNothing, reason: 'the payee view leaves the payee column out');
    await tester.tap(find.text('first'));
    await tester.tap(find.text(columnIdDate));
    await tester.pump();

    expect(
      services.preferenceController.getInt(
        ViewId.viewPayees.getViewPreferenceId(settingKeySidePanel + settingKeySelectedListItemId),
        -1,
      ),
      first.uniqueId,
    );

    // Tapping the sorted Date column flips it to descending, for the payees only
    final String sidePanelSortAscending = '$settingKeySidePanel$settingKeySortAscending';
    expect(
      services.preferenceController.getBool(ViewId.viewPayees.getViewPreferenceId(sidePanelSortAscending), true),
      false,
    );
    expect(
      services.preferenceController.getBool(ViewId.viewCategories.getViewPreferenceId(sidePanelSortAscending), true),
      true,
    );
  });

  testWidgets('the account pivots filter by type and show up-to-date totals', (WidgetTester tester) async {
    final Account checking = createTestAccount()
      ..fieldType.value = AccountType.checking
      ..isOpen = true;
    createTestAccount('Visa')
      ..fieldType.value = AccountType.credit
      ..isOpen = true;
    await pumpTestApp(tester, services, const ViewAccounts());

    checking.balance = 250;
    await tester.tap(find.byKey(const Key('key_toggle_show_bank')));
    await tester.pumpAndSettle();

    expect(tester.listItems<ViewAccounts>(), <Account>[checking]);
    expect(
      find.descendant(
        of: find.byKey(const Key('key_toggle_show_bank')),
        matching: find.text(getAmountAsStringUsingCurrency(250.0)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the category pivots filter by type, starting on all', (WidgetTester tester) async {
    final Category salary = createTestCategory('Salary', CategoryType.income);
    final Category food = createTestCategory('Food');
    await pumpTestApp(tester, services, const ViewCategories());
    expect(tester.listItems<ViewCategories>(), containsAll(<Category>[salary, food]));

    await tester.tap(find.byKey(const Key('key_toggle_show_income')));
    await tester.pumpAndSettle();

    expect(tester.listItems<ViewCategories>(), <Category>[salary]);
  });

  testWidgets('the categories chart sums each top category, leaving out the Split and transfers to deleted accounts', (
    WidgetTester tester,
  ) async {
    final Category food = createTestCategory('Food');
    final Category groceries = Data().categories.addNewCategory(name: 'Groceries', parentId: food.uniqueId);
    food.fieldSum.value.setAmount(-10);
    groceries.fieldSum.value.setAmount(-30);
    Data().categories.split.fieldSum.value.setAmount(-500);
    Data().categories.transferToDeletedAccount.fieldSum.value.setAmount(-700);
    await pumpTestApp(tester, services, const ViewCategories());

    final BreakdownChart chart = tester.getSidePanelSupport<ViewCategories>().onChart!(
      selectedIds: <int>[],
      showAsNativeCurrency: false,
    ) as BreakdownChart;

    expect(chart.list.map((PairXYY pair) => (pair.xText, pair.yValue1)), <(String, num)>[('Food', -40)]);
  });

  testWidgets('the stock pivots list the closed, the active or all securities', (WidgetTester tester) async {
    final Security closed = createTestSecurity('OLD');
    final Security active = createTestSecurity('NEW')..fieldHoldingShares.value = 10;
    await pumpTestApp(tester, services, const ViewStocks());
    expect(tester.listItems<ViewStocks>(), unorderedEquals(<Security>[closed, active]));

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.activeLabel)));
    await tester.pumpAndSettle();
    expect(tester.listItems<ViewStocks>(), <Security>[active]);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.closedLabel)));
    await tester.pumpAndSettle();
    expect(tester.listItems<ViewStocks>(), <Security>[closed]);
  });

  testWidgets('the events chart plots the net worth under the events', (WidgetTester tester) async {
    final Account checking = createTestAccount();
    createTestTransaction(checking, 'Employer', amount: 100, date: DateTime(2024, 1, 5));
    createTestTransaction(checking, 'Shop', amount: -40, date: DateTime(2024, 3, 5));
    Data().events.addNewEvent();
    await pumpTestApp(tester, services, const ViewEvents());

    final Widget chart = tester.getSidePanelSupport<ViewEvents>().onChart!(
      selectedIds: <int>[],
      showAsNativeCurrency: false,
    );
    await pumpTestApp(tester, services, SizedBox(width: 600, height: 400, child: chart));

    final List<FlSpot> netWorth = tester.widget<MyLineChart>(find.byType(MyLineChart)).dataPoints;
    expect((netWorth.first.y, netWorth.last.y), (100, 60));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a transfer whose other side is missing says so in the side panel', (WidgetTester tester) async {
    final Transaction orphan = createTestTransaction(createTestAccount(), 'Bank', isTransfer: true);
    await services.preferenceController.setInt(
      ViewId.viewTransactions.getViewPreferenceId(settingKeySelectedListItemId),
      orphan.uniqueId,
    );
    await pumpTestApp(tester, services, const ViewTransactions());

    final Widget panel = tester.getSidePanelSupport<ViewTransactions>().onTransactions!(
      selectedIds: <int>[orphan.uniqueId],
      showAsNativeCurrency: false,
    );

    expect((panel as CenterMessage).message, AppL10n.tr(AppTranslationKeys.missingTransfer));
  });

  testWidgets('the account add button opens the new account for editing', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const ViewAccounts());

    await tester.tap(find.byKey(Constants.keyAddNewItem));
    await tester.pumpAndSettle();

    expect(Data().accounts.length, 1);
    expect(find.text(_newItemTitle(AppTranslationKeys.account)), findsOneWidget);
  });

  testWidgets('cancelling the editor of a new account discards it, leaving no pending change', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount()
      ..fieldType.value = AccountType.checking
      ..isOpen = true;
    DataAccess.trackMutations.reset();
    await pumpTestApp(tester, services, const ViewAccounts());
    await tester.selectMoneyObject<ViewAccounts>(checking.uniqueId);

    await tester.tap(find.byKey(Constants.keyAddNewItem));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
    await tester.pumpAndSettle();

    expect(Data().accounts.iterableList(), <Account>[checking]);
    expect(DataAccess.trackMutations.isMutated(), isFalse);
    expect(find.text(AppL10n.tr(AppTranslationKeys.newBankAccount)), findsNothing);
    expect(
      tester.selectedIds<ViewAccounts>(),
      <int>[checking.uniqueId],
      reason: 'the account selected before is selected again',
    );
  });

  testWidgets('the category add button adds the new category under the selected one', (WidgetTester tester) async {
    final Category food = Data().categories.addNewCategory(name: 'Food');
    await pumpTestApp(tester, services, const ViewCategories());
    await tester.selectMoneyObject<ViewCategories>(food.uniqueId);

    await tester.tap(find.byKey(Constants.keyAddNewItem));
    await tester.pumpAndSettle();

    expect(Data().categories.iterableList().last.fieldParentId.value, food.uniqueId);
    // The dialog title "New Category" is also the new category's default name, so check the title itself.
    expect(tester.widget<MyAlertDialog>(find.byType(MyAlertDialog)).title, _newItemTitle(AppTranslationKeys.category));
  });

  testWidgets('an investment whose transaction is missing still shows the view header', (WidgetTester tester) async {
    // An orphaned investment: no transaction shares its id, so it can only jump to its stock.
    const int orphanId = 4242;
    Data().investments.appendMoneyObject(
      Investment(
        id: orphanId,
        security: createTestSecurity('ACME').uniqueId,
        unitPrice: 1,
        units: 1,
        investmentType: InvestmentType.buy.index,
        tradeType: InvestmentTradeType.buy.index,
        data: Data(),
      ),
    );
    await services.preferenceController.setInt(
      ViewId.viewInvestments.getViewPreferenceId(settingKeySelectedListItemId),
      orphanId,
    );
    await pumpTestApp(tester, services, const ViewInvestments());
    expect(tester.takeException(), isNull);
    expect(find.byType(ViewHeader), findsOneWidget);
  });

  testWidgets('the stocks side panel copy has no investments to copy when no security is selected', (
    WidgetTester tester,
  ) async {
    createTestSecurity('ACME');
    services.preferenceController.selectedSidePanelTabId = SidePanelSubViewEnum.transactions;
    final List<String> copied = recordClipboard(tester);
    await pumpTestApp(tester, services, const ViewStocks());
    await tester.tap(find.byKey(Constants.keyCopyListToClipboardHeaderSidePanel));
    await tester.pump();
    expect(copied.single, '\uFEFF');
    await dismissSnackBars(tester);
  });

  testWidgets('selecting an investment in the stocks side panel offers to jump to its account or transaction', (
    WidgetTester tester,
  ) async {
    final Security acme = createTestSecurity('ACME');
    final Account brokerage = createTestAccount('Brokerage')
      ..fieldType.value = AccountType.investment
      ..isOpen = true;
    final Transaction purchase = createTestTransaction(brokerage, 'Broker', amount: -100);
    Data().investments.appendMoneyObject(
      Investment(
        id: purchase.uniqueId,
        security: acme.uniqueId,
        unitPrice: 10,
        units: 10,
        investmentType: InvestmentType.buy.index,
        tradeType: InvestmentTradeType.buy.index,
        data: Data(),
      ),
    );
    services.preferenceController.selectedSidePanelTabId = SidePanelSubViewEnum.transactions;
    await services.preferenceController.setInt(
      ViewId.viewStocks.getViewPreferenceId(settingKeySelectedListItemId),
      acme.uniqueId,
    );
    services.preferenceController.sidePanelHeight = Constants.sidePanelHeightExpandedDefault;
    services.preferenceController.isSidePanelExpanded = true;
    await pumpTestApp(
      tester,
      services,
      const ViewStocks(),
      size: Size(testWindowSize.width, testWindowSize.height * 2),
    );

    final Finder jumpTo = find.descendant(
      of: find.byType(SidePanel),
      matching: find.byTooltip(AppL10n.tr(AppTranslationKeys.switchView)),
    );
    expect(jumpTo, findsNothing, reason: 'no investment is selected in the side panel yet');

    final Finder investmentRow = find.descendant(of: find.byType(SidePanel), matching: find.byType(MyListItem));
    await tester.tap(find.descendant(of: investmentRow, matching: find.text('BUY')).first);
    await tester.pumpAndSettle();
    await tester.tap(jumpTo);
    await tester.pumpAndSettle();

    final Finder menu = find.byType(PopupMenuItem<int>);
    expect(find.descendant(of: menu, matching: find.text(AppL10n.tr(AppTranslationKeys.navAccounts))), findsOneWidget);
    await tester.tap(find.descendant(of: menu, matching: find.text(AppL10n.tr(AppTranslationKeys.navTransactions))));
    await tester.pumpAndSettle();

    expect(services.navigationController.currentView, ViewId.viewTransactions);
    expect(
      services.preferenceController.getInt(ViewId.viewTransactions.getViewPreferenceId(settingKeySelectedListItemId)),
      purchase.uniqueId,
    );
  });

  testWidgets('the details tab puts the selected item actions in the side panel header', (WidgetTester tester) async {
    final Security acme = createTestSecurity('ACME');
    services.preferenceController.selectedSidePanelTabId = SidePanelSubViewEnum.details;
    await services.preferenceController.setInt(
      ViewId.viewStocks.getViewPreferenceId(settingKeySelectedListItemId),
      acme.uniqueId,
    );
    await pumpTestApp(tester, services, const ViewStocks());

    final Finder header = find.byType(SidePanelHeader);
    for (final Key key in <Key>[Constants.keyEditSelectedItems, const Key('key_copy_money_object_card')]) {
      expect(find.descendant(of: header, matching: find.byKey(key)), findsOneWidget);
    }
  });

  testWidgets('the stock details add the splits and dividends to the card', (WidgetTester tester) async {
    final Security acme = createTestSecurity('ACME');
    await pumpTestApp(tester, services, const ViewStocks());

    await pumpTestApp(
      tester,
      services,
      tester.getSidePanelSupport<ViewStocks>().onDetails!(selectedIds: <int>[acme.uniqueId]),
    );

    expect(find.text(_noItems(AppTranslationKeys.splits)), findsOneWidget);
    expect(find.text(_noItems(AppTranslationKeys.dividend)), findsOneWidget);
    // The side panel's header has the card's actions.
    expect(find.byKey(Constants.keyEditSelectedItems), findsNothing);
  });

  testWidgets('the stock details list each dividend on its date, as the app writes dates, and their total', (
    WidgetTester tester,
  ) async {
    final Security acme = createTestSecurity('ACME')
      ..dividends = <Dividend>[Dividend(DateTime(2024, 3, 15), 1.5), Dividend(DateTime(2024, 6, 14), 2)];
    await pumpTestApp(tester, services, const ViewStocks());

    await pumpTestApp(
      tester,
      services,
      tester.getSidePanelSupport<ViewStocks>().onDetails!(selectedIds: <int>[acme.uniqueId]),
    );

    final List<LabelAndValue> rows = tester.widgetList<LabelAndValue>(find.byType(LabelAndValue)).toList();
    expect(rows.map((LabelAndValue row) => row.caption), <String>[
      dateToString(DateTime(2024, 3, 15)),
      dateToString(DateTime(2024, 6, 14)),
      AppL10n.tr(AppTranslationKeys.total),
    ]);
    expect(rows.map((LabelAndValue row) => row.value), <double>[1.5, 2, 3.5]);
    expect(find.text(DateTime(2024, 3, 15).toString()), findsNothing);
  });

  testWidgets('the rental details list the renters with the card', (WidgetTester tester) async {
    final RentBuilding building = Data().rentBuildings.appendNewMoneyObject(
      RentBuilding()..fieldName.value = 'Duplex',
      fireNotification: false,
    );
    building.data = Data();
    for (final String unit in <String>['Upstairs', 'Downstairs']) {
      Data().rentUnits.appendNewMoneyObject(
        RentUnit()
          ..fieldName.value = unit
          ..fieldBuilding.value = building.uniqueId,
        fireNotification: false,
      );
    }
    await pumpTestApp(tester, services, const ViewRentals());

    await pumpTestApp(
      tester,
      services,
      tester.getSidePanelSupport<ViewRentals>().onDetails!(selectedIds: <int>[building.uniqueId]),
    );

    expect(find.text('Upstairs'), findsOneWidget);
    expect(find.text('Downstairs'), findsOneWidget);
  });

  testWidgets('the header scroll buttons move the list to its top, its selection and its bottom', (
    WidgetTester tester,
  ) async {
    final List<Security> securities = <Security>[
      for (int i = 0; i < _scrollingSecurityCount; i++) createTestSecurity('S${i.toString().padLeft(2, '0')}'),
    ];
    await services.preferenceController.setInt(
      ViewId.viewStocks.getViewPreferenceId(settingKeySelectedListItemId),
      securities[_scrollingSecurityCount ~/ 2].uniqueId,
    );
    await pumpTestApp(tester, services, const ViewStocks());

    await tester.tap(find.byTooltip(SharedStrings.tooltipScrollToBottom));
    await tester.pumpAndSettle();
    final ScrollPosition position = _stocksListPosition(tester);
    expect(position.pixels, position.maxScrollExtent);

    await tester.tap(find.byTooltip(SharedStrings.tooltipScrollToTop));
    await tester.pumpAndSettle();
    expect(position.pixels, 0);

    await tester.tap(find.byTooltip(SharedStrings.tooltipScrollToSelection));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    expect(position.pixels, lessThan(position.maxScrollExtent));
  });

  testWidgets('the header clear filters button shows every item again', (WidgetTester tester) async {
    createTestSecurity('ACME');
    createTestSecurity('BETA');
    await pumpTestApp(tester, services, const ViewStocks());
    tester.widget<ViewHeader>(find.byType(ViewHeader)).onTextFilterChanged!('ACME');
    await tester.pumpAndSettle();
    expect(tester.listLength<ViewStocks>(), 1);

    await tester.tap(
      find.descendant(
        of: find.byType(ViewHeader),
        matching: find.byIcon(CupertinoIcons.line_horizontal_3_decrease_circle),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.listLength<ViewStocks>(), 2);
    expect(
      services.preferenceController.getString(ViewId.viewStocks.getViewPreferenceId(settingKeyFilterText)),
      isEmpty,
    );
  });

  testWidgets('the stocks side panel transactions add the split columns only for a security that split', (
    WidgetTester tester,
  ) async {
    final Security acme = createTestSecurity('ACME')
      ..splitsHistory = <StockSplit>[
        StockSplit(date: DateTime(2021), security: 0, numerator: 2, denominator: 1, data: Data()),
      ];
    final Security beta = createTestSecurity('BETA');
    final Account brokerage = createTestAccount('Brokerage')
      ..fieldType.value = AccountType.investment
      ..isOpen = true;
    for (final Security security in <Security>[acme, beta]) {
      final Transaction purchase = createTestTransaction(brokerage, 'Broker', amount: -100);
      Data().investments.appendMoneyObject(
        Investment(
          id: purchase.uniqueId,
          security: security.uniqueId,
          unitPrice: 10,
          units: 10,
          investmentType: InvestmentType.buy.index,
          tradeType: InvestmentTradeType.buy.index,
          data: Data(),
        ),
      );
    }
    services.preferenceController.selectedSidePanelTabId = SidePanelSubViewEnum.transactions;
    services.preferenceController.sidePanelHeight = Constants.sidePanelHeightExpandedDefault;
    services.preferenceController.isSidePanelExpanded = true;
    await services.preferenceController.setInt(
      ViewId.viewStocks.getViewPreferenceId(settingKeySelectedListItemId),
      acme.uniqueId,
    );
    await pumpTestApp(
      tester,
      services,
      const ViewStocks(),
      size: Size(testWindowSize.width, testWindowSize.height * 2),
    );
    int sidePanelColumnCount() => tester
        .widget<AdaptiveListColumnsOrRows>(
          find.descendant(of: find.byType(SidePanel), matching: find.byType(AdaptiveListColumnsOrRows)),
        )
        .fieldDefinitions
        .length;

    final int withSplits = sidePanelColumnCount();
    // its symbol in the main list, above the side panel
    await tester.tap(find.text(beta.fieldSymbol.value).first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(sidePanelColumnCount(), lessThan(withSplits));
  });
}
