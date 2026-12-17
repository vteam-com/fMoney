import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/cards/rental_pnl_card.dart';
import 'package:money/views/panels/list/rentals_side_panel.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// Height given to the side panel content, like the expanded side panel.
const double _panelHeight = 500;

void main() {
  late AppServices services;
  late Account checking;
  late Category rent;
  late Category taxes;
  late RentBuilding building;

  /// Adds a transaction of [amount] in [category] dated in [year].
  void addTransaction(Category category, double amount, int year) {
    final Transaction transaction = createTestTransaction(checking, 'Tenant', category: category);
    transaction.fieldDateTime.value = DateTime(year, 6, 1);
    transaction.fieldAmount.value.setAmount(amount);
  }

  setUp(() async {
    resetTestData();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    services = createTestServices();
    await services.preferenceController.init();
    rent = Data().categories.addNewCategory(name: 'Rent', type: CategoryType.income);
    taxes = Data().categories.addNewCategory(name: 'Taxes', type: CategoryType.expense);
    checking = createTestAccount();
    building = RentBuilding.fromJson(<String, dynamic>{
      'Id': 1,
      'Name': 'Duplex',
      'CategoryForIncome': rent.uniqueId,
      'CategoryForTaxes': taxes.uniqueId,
    }, Data());
    Data().rentBuildings.appendMoneyObject(building);
    // Nothing in 2023: a year of operation without activity still gets its card and chart point.
    addTransaction(rent, 1000, 2022);
    addTransaction(rent, 1200, 2024);
    addTransaction(taxes, -300, 2024);
    Data().rentBuildings.onAllDataLoaded();
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps [content] [width] wide and [_panelHeight] tall, as the side panel lays it out.
  Future<void> pumpPanel(WidgetTester tester, Widget content, {double width = 1000}) async {
    await pumpTestApp(
      tester,
      services,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, height: _panelHeight, child: content),
      ),
    );
  }

  /// The P&L sub-view for [selectedIds].
  Widget pnlFor(List<int> selectedIds) =>
      ViewRentalsSidePanel.getSubViewContentForPnL(selectedIds: selectedIds, showAsNativeCurrency: true);

  testWidgets('the P&L asks to pick a rental when none is selected', (WidgetTester tester) async {
    await pumpPanel(tester, pnlFor(<int>[]));
    expect(find.text('Select a rental property to see its profit & loss'), findsOneWidget);
  });

  testWidgets('the P&L and the chart report a selection that is no longer a rental', (WidgetTester tester) async {
    final List<int> stale = <int>[building.uniqueId + 1];
    await pumpPanel(tester, pnlFor(stale));
    expect(find.text('Rental property not found'), findsOneWidget);

    await pumpPanel(
      tester,
      ViewRentalsSidePanel.getSubViewContentForChart(selectedIds: stale, showAsNativeCurrency: true),
    );
    expect(find.text('Rental property not found'), findsOneWidget);
  });

  testWidgets('the P&L shows a card per year of operation, idle ones included, and a lifetime card, wide and narrow', (
    WidgetTester tester,
  ) async {
    for (final double width in <double>[1000, 360]) {
      await pumpPanel(tester, pnlFor(<int>[building.uniqueId]), width: width);

      final List<RentalPnLCard> cards = tester.widgetList<RentalPnLCard>(find.byType(RentalPnLCard)).toList();
      expect(cards.map((RentalPnLCard card) => card.customTitle ?? '${card.pnl.date.year}'), <String>[
        '2022',
        '2023',
        '2024',
        'Lifetime profit & loss',
      ]);
      expect(cards.map((RentalPnLCard card) => card.pnl.profit), <double>[1000, 0, 900, 1900]);
      expect(cards.map((RentalPnLCard card) => card.onCaptionTap != null), <bool>[true, true, true, false]);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the P&L shares the profit between the owners, on the card and in its copy', (
    WidgetTester tester,
  ) async {
    building
      ..fieldOwnershipName1.value = 'Alice'
      ..fieldOwnershipPercentage1.value = 60
      ..fieldOwnershipName2.value = 'Bob'
      ..fieldOwnershipPercentage2.value = 40;
    Data().rentBuildings.onAllDataLoaded();
    await pumpPanel(tester, pnlFor(<int>[building.uniqueId]));

    // The 2022 card: 60% and 40% of its 1000 profit
    final Finder card2022 = find.ancestor(of: find.text('2022'), matching: find.byType(RentalPnLCard));
    expect(find.descendant(of: card2022, matching: find.text('  Alice (60.0%)')), findsOneWidget);
    expect(find.descendant(of: card2022, matching: find.text('  Bob (40.0%)')), findsOneWidget);
    expect(building.lifeTimePnL.toString(), contains('Alice (60.0%):'));
    expect(building.lifeTimePnL.toString(), contains('Bob (40.0%):'));
  });

  testWidgets('tapping a yearly card caption opens Categories on the category of that role', (
    WidgetTester tester,
  ) async {
    await pumpPanel(tester, pnlFor(<int>[building.uniqueId]));

    final Finder card2024 = find.ancestor(of: find.text('2024'), matching: find.byType(RentalPnLCard));
    await tester.tap(find.descendant(of: card2024, matching: find.text('Taxes')));
    await tester.pumpAndSettle();

    expect(services.navigationController.currentView, ViewId.viewCategories);
    expect(
      services.preferenceController.getInt(ViewId.viewCategories.getViewPreferenceId(settingKeySelectedListItemId)),
      taxes.uniqueId,
    );
  });

  testWidgets('the chart of a selected rental plots the profit and income of each year of operation', (
    WidgetTester tester,
  ) async {
    await pumpPanel(
      tester,
      ViewRentalsSidePanel.getSubViewContentForChart(
        selectedIds: <int>[building.uniqueId],
        showAsNativeCurrency: true,
      ),
    );

    final List<PairXYY> points = tester.widget<Chart>(find.byType(Chart)).list;
    expect(points.map((PairXYY p) => p.xText), <String>['2022', '2023', '2024']);
    expect(points.map((PairXYY p) => p.yValue1), <double>[1000, 0, 900]);
    expect(points.map((PairXYY p) => p.yValue2), <double>[1000, 0, 1200]);
    expect(tester.takeException(), isNull);
  });
}
