import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/recurring/views/budget_panel.dart';
import 'package:money/widgets/pickers/token_text_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// Height given to the panel, like one of the two budget panels of the Cash flow view.
const double _panelHeight = 600;

/// Width of a phone screen.
const double _narrowWidth = 360;

/// Year all the fixture transactions are dated in.
const int _year = 2024;

void main() {
  late AppServices services;
  late Account checking;

  setUp(() async {
    resetTestData();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    services = createTestServices();
    await services.preferenceController.init();
    checking = createTestAccount();
  });

  tearDown(() => disposeTestServices(services));

  /// Creates an expense category named [name] with a monthly [budget].
  Category addBudgetedCategory(String name, double budget) {
    final Category category = createTestCategory(name);
    category.fieldBudget.value.setAmount(budget);
    return category;
  }

  /// Adds a transaction of [amount] in [category] dated the first of [month] of [_year].
  void addTransaction(Category category, double amount, int month) {
    final Transaction transaction = createTestTransaction(checking, 'Store', category: category);
    transaction.fieldDateTime.value = DateTime(_year, month);
    transaction.fieldAmount.value.setAmount(amount);
  }

  /// Adds Rent (-1000/month, budget 1200), Food (-300/month, budget 300) and Fun (-500/month, budget 50).
  void addThreeBudgetedCategories() {
    final Category rent = addBudgetedCategory('Rent', 1200);
    addTransaction(rent, -1000, 1);
    addTransaction(rent, -1000, 2);
    final Category food = addBudgetedCategory('Food', 300);
    addTransaction(food, -400, 1);
    addTransaction(food, -500, 3);
    final Category fun = addBudgetedCategory('Fun', 50);
    addTransaction(fun, -500, 6);
  }

  /// Pumps the expense budget panel [width] wide.
  Future<void> pumpExpensePanel(WidgetTester tester, {double width = 1000}) async {
    await pumpTestApp(
      tester,
      services,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          height: _panelHeight,
          child: PanelBudget(
            title: 'Expenses',
            categoryTypes: const <CategoryType>[CategoryType.expense, CategoryType.recurringExpense],
            dateRangeSearch: DateRange.fromStarEndYears(_year, _year),
            minYear: _year,
            maxYear: _year,
          ),
        ),
      ),
    );
  }

  /// The category names of the budget rows, top to bottom.
  List<String> rowOrder(WidgetTester tester) {
    final List<Element> rows = find.byType(TokenText).evaluate().toList()
      ..sort(
        (Element a, Element b) => tester
            .getTopLeft(find.byWidget(a.widget))
            .dy
            .compareTo(
              tester.getTopLeft(find.byWidget(b.widget)).dy,
            ),
      );
    return rows.map((Element row) => (row.widget as TokenText).text).toList();
  }

  /// Taps the column header captioned [caption] and returns the row order it gives.
  Future<List<String>> sortBy(WidgetTester tester, String caption) async {
    await tester.tap(find.text(caption));
    await tester.pumpAndSettle();
    return rowOrder(tester);
  }

  testWidgets('the column headers sort the budget rows', (WidgetTester tester) async {
    addThreeBudgetedCategories();
    await pumpExpensePanel(tester);

    // By default the rows are sorted by all-time total, largest first.
    expect(rowOrder(tester), <String>['Fun', 'Food', 'Rent']);

    expect(await sortBy(tester, AppL10n.tr(AppTranslationKeys.allTime)), <String>['Rent', 'Food', 'Fun']);
    expect(await sortBy(tester, AppL10n.tr(AppTranslationKeys.category)), <String>['Food', 'Fun', 'Rent']);
    expect(await sortBy(tester, AppL10n.tr(AppTranslationKeys.category)), <String>['Rent', 'Fun', 'Food']);
    expect(await sortBy(tester, AppL10n.tr(AppTranslationKeys.budgetedPerMonth)), <String>['Rent', 'Food', 'Fun']);
    // The yearly budget is the same column as the monthly one, so tapping it flips the direction.
    expect(await sortBy(tester, AppL10n.tr(AppTranslationKeys.budgetedPerYear)), <String>['Fun', 'Food', 'Rent']);
    expect(await sortBy(tester, AppL10n.tr(AppTranslationKeys.actualPerMonth)), <String>['Rent', 'Fun', 'Food']);
    expect(await sortBy(tester, AppL10n.tr(AppTranslationKeys.actualPerYear)), <String>['Rent', 'Fun', 'Food']);
    expect(await sortBy(tester, AppL10n.tr(AppTranslationKeys.actualPerYear)), <String>['Food', 'Fun', 'Rent']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the list says so when no expense category has a budget', (WidgetTester tester) async {
    addTransaction(createTestCategory('Food'), -40, 1);
    await pumpExpensePanel(tester);

    expect(find.text(AppL10n.tr(AppTranslationKeys.noBudgetIncomeCategoryFound)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('picking Suggestion shows the expense suggestions and remembers the choice', (
    WidgetTester tester,
  ) async {
    addThreeBudgetedCategories();
    await pumpExpensePanel(tester);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.suggestion)));
    await tester.pumpAndSettle();

    expect(services.preferenceController.budgetViewAsForExpenses, BudgetViewAs.suggestions);
    expect(services.preferenceController.budgetViewAsForIncomes, BudgetViewAs.list);
    expect(find.text(AppL10n.tr(AppTranslationKeys.budgetedPerMonth)), findsNothing);
    for (final String name in <String>['Rent', 'Food', 'Fun']) {
      expect(find.byWidgetPredicate((Widget w) => w is TokenText && w.text == name), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  group('the row menu', () {
    /// Opens the menu of the only budget row and picks the entry titled [title].
    Future<void> pickMenuEntry(WidgetTester tester, String title) async {
      await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
      await tester.pumpAndSettle();
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    testWidgets('jumps to the category in the Categories view', (WidgetTester tester) async {
      final Category rent = addBudgetedCategory('Rent', 1200);
      addTransaction(rent, -1000, 1);
      await pumpExpensePanel(tester);

      await pickMenuEntry(tester, AppL10n.tr(AppTranslationKeys.navCategories));

      expect(services.navigationController.currentView, ViewId.viewCategories);
      expect(
        services.preferenceController.getInt(ViewId.viewCategories.getViewPreferenceId(settingKeySelectedListItemId)),
        rent.uniqueId,
      );
    });

    testWidgets('edits the category and shows the change on Apply', (WidgetTester tester) async {
      final Category rent = addBudgetedCategory('Rent', 1200);
      addTransaction(rent, -1000, 1);
      await pumpExpensePanel(tester);

      await pickMenuEntry(
        tester,
        '${AppL10n.tr(AppTranslationKeys.edit)} ${AppL10n.tr(AppTranslationKeys.category)}',
      );
      expect(find.text('${AppL10n.tr(AppTranslationKeys.edit)} Rent'), findsOneWidget);

      await tester.enterText(
        find.byWidgetPredicate((Widget w) => w is EditableText && w.controller.text == 'Rent'),
        'Housing',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
      await tester.pumpAndSettle();

      expect(rent.fieldName.value, 'Housing');
      expect(rowOrder(tester), <String>['Housing']);
      await dismissSnackBars(tester);
    });
  });

  group('in a narrow panel', () {
    /// Pumps the expense panel at a phone width, which lays it out as a summary.
    Future<void> pumpNarrow(WidgetTester tester) => pumpExpensePanel(tester, width: _narrowWidth);

    testWidgets('shows the summary instead of the table, whatever the screen width', (WidgetTester tester) async {
      addThreeBudgetedCategories();
      await pumpNarrow(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.monthlyBudgeted)), findsOneWidget);
      expect(find.text(AppL10n.tr(AppTranslationKeys.budgetedPerMonth)), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the accuracy and variance of the budget', (WidgetTester tester) async {
      addThreeBudgetedCategories();
      await pumpNarrow(tester);

      // Budgeted -1550/month for -1800/month spent.
      expect(find.textContaining('86.11%'), findsOneWidget);
      expect(find.textContaining('16.13%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('says accuracy is undefined with no budget and no spending', (WidgetTester tester) async {
      await pumpNarrow(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.budgetAccuracyBothZero)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('says percentages need spending when a budget has none', (WidgetTester tester) async {
      addBudgetedCategory('Rent', 1200);
      await pumpNarrow(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.budgetAccuracyActualZero)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('says variance is undefined when the budgets add up to zero', (WidgetTester tester) async {
      final Category rent = addBudgetedCategory('Rent', 100);
      addTransaction(rent, -100, 1);
      addBudgetedCategory('Refunds', -100);
      await pumpNarrow(tester);

      expect(find.textContaining(AppL10n.tr(AppTranslationKeys.budgetVarianceUndefined)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
