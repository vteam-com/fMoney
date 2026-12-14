import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/charts/sankey_panel.dart';
import 'package:money/views/panels/charts/trend_tooltip_entry_model.dart';
import 'package:money/views/panels/charts/trend_tooltip_widget.dart';
import 'package:money/widgets/sankey/sankey_painter_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  /// Adds a transaction of [amount] in [category] to [account].
  Transaction addTransaction(Account account, Category? category, double amount) =>
      createTestTransaction(account, 'Payee', category: category)..fieldAmount.value.setAmount(amount);

  /// Returns a point inside the first expense node, at the top of the right column.
  Offset firstExpenseNode(WidgetTester tester) {
    final Rect chart = tester.getRect(find.byType(SankeyWidget));
    return Offset(chart.right - 10, chart.top + 5);
  }

  testWidgets('Sankey sorts by exact amount, nets refunds into money in and expands splits', (
    WidgetTester tester,
  ) async {
    final Account account = createTestAccount();
    final Category salary = Data().categories.addNewCategory(name: 'Salary', type: CategoryType.income);
    final Category bonus = Data().categories.addNewCategory(name: 'Bonus', type: CategoryType.income);
    final Category rent = Data().categories.addNewCategory(name: 'Rent', type: CategoryType.expense);
    final Category refunds = Data().categories.addNewCategory(name: 'Refunds', type: CategoryType.expense);

    addTransaction(account, salary, 10.4);
    addTransaction(account, bonus, 10.9);
    addTransaction(account, rent, -100);
    addTransaction(account, refunds, 5);
    final Transaction split = addTransaction(account, null, -50);
    Data().splits.appendMoneyObject(
      TransactionSplit(
        id: 1,
        transactionId: split.uniqueId,
        categoryId: rent.uniqueId,
        payeeId: -1,
        amount: -50,
        transferId: -1,
        memo: '',
        flags: 0,
        budgetBalanceDate: null,
        data: Data(),
      ),
    );

    await pumpTestApp(tester, services, const SankeyPanel(minYear: 2024, maxYear: 2024));

    final SankeyWidget sankey = tester.widget<SankeyWidget>(find.byType(SankeyWidget));
    expect(sankey.data.incomes.map((SanKeyEntry e) => e.name), <String>['Bonus', 'Salary', 'Refunds']);
    expect(sankey.data.expenses.map((SanKeyEntry e) => e.name), <String>['Rent']);
    expect(sankey.data.expenses.single.value, -150);
  });

  testWidgets('Sankey shows a tooltip on hover, drills down on click and back from the breadcrumb', (
    WidgetTester tester,
  ) async {
    final Account account = createTestAccount();
    final Category house = Data().categories.addNewCategory(name: 'House', type: CategoryType.expense);
    final Category repairs = Data().categories.addNewCategory(
      name: 'Repairs',
      type: CategoryType.expense,
      parentId: house.uniqueId,
    );
    addTransaction(account, Data().categories.addNewCategory(name: 'Salary', type: CategoryType.income), 100);
    addTransaction(account, repairs, -40);

    await pumpTestApp(tester, services, const SankeyPanel(minYear: 2024, maxYear: 2024));

    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(firstExpenseNode(tester));
    await tester.pump();
    expect(find.byType(TrendTooltipWidget), findsOneWidget);

    await tester.tapAt(firstExpenseNode(tester));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    expect(find.text('All categories'), findsOneWidget);
    expect(tester.widget<SankeyWidget>(find.byType(SankeyWidget)).data.expenses.single.path, 'House:Repairs');

    await tester.tap(find.text('All categories'));
    await tester.pumpAndSettle();
    expect(find.text('All categories'), findsNothing);
  });

  /// Adds a 2023 and a 2024 salary, and Food spending in both years with a refund in 2024.
  void addTwoYearsOfIncomeAndFood() {
    final Account account = createTestAccount();
    final Category salary = Data().categories.addNewCategory(name: 'Salary', type: CategoryType.income);
    final Category food = Data().categories.addNewCategory(name: 'Food', type: CategoryType.expense);
    for (final (int year, double pay, double spent) in <(int, double, double)>[(2023, 800, -200), (2024, 1000, -300)]) {
      addTransaction(account, salary, pay).fieldDateTime.value = DateTime(year, 3);
      addTransaction(account, food, spent).fieldDateTime.value = DateTime(year, 4);
    }
    addTransaction(account, food, 50).fieldDateTime.value = DateTime(2024, 5);
  }

  /// Returns the on-screen center of each node of the Sankey, by the name of the entry it stands for.
  Map<String, Offset> nodeCenters(WidgetTester tester) {
    final SankeyWidget sankey = tester.widget<SankeyWidget>(find.byType(SankeyWidget));
    final Rect chart = tester.getRect(find.byType(SankeyWidget));
    final SankeyLayout layout = SankeyLayout.compute(
      data: sankey.data,
      width: chart.width,
      colors: sankey.colors,
      compact: sankey.compactView,
    );
    return <String, Offset>{
      for (final SankeyNode node in layout.nodes) node.entry.name: chart.topLeft + node.rect.center,
    };
  }

  /// Hovers the mouse at [position] and returns the labels of the tooltip rows shown, by row value.
  Future<Map<String, String>> hoverTooltip(WidgetTester tester, TestGesture mouse, Offset position) async {
    await mouse.moveTo(position);
    await tester.pump();
    final TrendTooltipWidget tooltip = tester.widget<TrendTooltipWidget>(find.byType(TrendTooltipWidget));
    return <String, String>{for (final TrendTooltipEntry row in tooltip.entries) row.label: row.value};
  }

  testWidgets('Sankey tooltips show the share of income, the change, the money in and out, and the parts', (
    WidgetTester tester,
  ) async {
    addTwoYearsOfIncomeAndFood();
    await pumpTestApp(tester, services, const SankeyPanel(minYear: 2024, maxYear: 2024));
    final Map<String, Offset> nodes = nodeCenters(tester);
    final SankeyWidget sankey = tester.widget<SankeyWidget>(find.byType(SankeyWidget));
    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);

    // The expenses total: its share reads as a share of the income
    final Map<String, String> expenses = await hoverTooltip(tester, mouse, nodes[sankey.data.expenseTotal.name]!);
    expect(expenses[AppL10n.tr(AppTranslationKeys.sankeyShare)], endsWith('of income'));

    // Food was spent and refunded, and compares to the year before
    final Map<String, String> food = await hoverTooltip(tester, mouse, nodes['Food']!);
    expect(food.keys, contains(AppL10n.tr(AppTranslationKeys.sankeyMoneyIn)));
    expect(food.keys, contains(AppL10n.tr(AppTranslationKeys.sankeyMoneyOut)));
    expect(food.keys, contains(AppL10n.tr(AppTranslationKeys.sankeyChangeVsPrevious)));

    // The saved total lists where the money went
    final Map<String, String> saved = await hoverTooltip(tester, mouse, nodes[sankey.data.savedTotal.name]!);
    expect(sankey.data.destinations, isNotEmpty);
    expect(saved.keys, containsAll(sankey.data.destinations.map((SanKeyEntry e) => e.name)));
  });

  testWidgets('Sankey averages per month on request', (WidgetTester tester) async {
    addTwoYearsOfIncomeAndFood();
    await pumpTestApp(tester, services, const SankeyPanel(minYear: 2024, maxYear: 2024));
    final double total = tester.widget<SankeyWidget>(find.byType(SankeyWidget)).data.incomeTotal.value;

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.sankeyAveragePerMonth)));
    await tester.pumpAndSettle();

    final double perMonth = tester.widget<SankeyWidget>(find.byType(SankeyWidget)).data.incomeTotal.value;
    expect(perMonth, lessThan(total));
    expect(perMonth, greaterThan(0));
  });

  testWidgets('Sankey breadcrumb goes back up one level of a deep category', (WidgetTester tester) async {
    final Account account = createTestAccount();
    final Category house = Data().categories.addNewCategory(name: 'House', type: CategoryType.expense);
    final Category repairs = Data().categories.addNewCategory(
      name: 'Repairs',
      type: CategoryType.expense,
      parentId: house.uniqueId,
    );
    final Category roof = Data().categories.addNewCategory(
      name: 'Roof',
      type: CategoryType.expense,
      parentId: repairs.uniqueId,
    );
    addTransaction(account, Data().categories.addNewCategory(name: 'Salary', type: CategoryType.income), 100);
    addTransaction(account, roof, -40);
    await pumpTestApp(tester, services, const SankeyPanel(minYear: 2024, maxYear: 2024));

    /// Drills into the first expense node.
    Future<void> drillDown() async {
      await tester.tapAt(firstExpenseNode(tester));
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
    }

    await drillDown();
    await drillDown();
    expect(tester.widget<SankeyWidget>(find.byType(SankeyWidget)).data.expenses.single.path, 'House:Repairs:Roof');

    await tester.tap(find.text('House'));
    await tester.pumpAndSettle();
    expect(tester.widget<SankeyWidget>(find.byType(SankeyWidget)).data.expenses.single.path, 'House:Repairs');
  });

  testWidgets('Sankey double-click on a category opens its transactions', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await services.preferenceController.init();
    addTwoYearsOfIncomeAndFood();
    await pumpTestApp(tester, services, const SankeyPanel(minYear: 2024, maxYear: 2024));
    final Offset food = nodeCenters(tester)['Food']!;

    await tester.tapAt(food);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(food);
    await tester.pumpAndSettle();

    expect(services.preferenceController.currentView, ViewId.viewTransactions);
  });

  testWidgets('Sankey fits a narrow panel', (WidgetTester tester) async {
    addTwoYearsOfIncomeAndFood();
    await pumpTestApp(
      tester,
      services,
      const Center(child: SizedBox(width: 360, child: SankeyPanel(minYear: 2024, maxYear: 2024))),
    );

    expect(find.byType(SankeyWidget), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
