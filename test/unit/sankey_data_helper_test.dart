import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/panels/charts/sankey_data_helper.dart';
import 'package:money/widgets/sankey/sankey_painter_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(resetTestData);
  tearDown(() => Data().clearExistingData());

  /// Creates an account of [type].
  Account account(AccountType type, [String name = 'Checking']) => createTestAccount(name)..fieldType.value = type;

  /// Adds a transaction of [amount] in [category] to [to], dated [date] (May 1st, 2024 by default).
  Transaction add(Account to, Category? category, double amount, {DateTime? date, bool isTransfer = false}) {
    final Transaction t = createTestTransaction(to, 'Payee', category: category, isTransfer: isTransfer)
      ..fieldAmount.value.setAmount(amount);
    if (date != null) {
      t.fieldDateTime.value = date;
    }
    return t;
  }

  /// Creates a category named [name] of [type], under [parent] when given.
  Category category(String name, CategoryType type, [Category? parent]) =>
      Data().categories.addNewCategory(name: name, type: type, parentId: parent?.uniqueId ?? -1);

  /// Builds the chart for 2024.
  SankeyData build2024({String? drillPath, SankeyAveraging averaging = SankeyAveraging.total}) =>
      buildSankeyData(minYear: 2024, maxYear: 2024, drillPath: drillPath, averaging: averaging);

  /// Names of [entries], in order.
  List<String> names(List<SanKeyEntry> entries) => entries.map((SanKeyEntry e) => e.name).toList();

  test('nets a category branch and shows it on the side its net amount falls on', () {
    final Account checking = account(AccountType.checking);
    final Category house = category('House', CategoryType.income);
    add(checking, house, 100);
    add(checking, category('Repairs', CategoryType.expense, house), -60);

    final SankeyData data = build2024();
    expect(names(data.incomes), <String>['House']);
    expect(data.incomes.single.value, 40);
    expect(data.incomes.single.moneyIn, 100);
    expect(data.incomes.single.moneyOut, -60);
    expect(data.expenses, isEmpty);
  });

  test('marks investment income and splits the incomes total into earned and investment income', () {
    final Account checking = account(AccountType.checking);
    add(checking, category('Salary', CategoryType.income), 100);
    add(checking, category('Dividends', CategoryType.investment), 50);

    final SankeyData data = build2024();
    expect(data.incomes.last.kind, SankeyEntryKind.investment);
    expect(data.incomes.first.kind, SankeyEntryKind.category);
    expect(data.incomeTotal.breakdown.map((SanKeyEntry e) => e.value), <double>[100, 50]);
  });

  test('rolls a parentless category named with a full path into its root', () {
    final Account checking = account(AccountType.checking);
    final Category house = category('House', CategoryType.expense);
    final Category orphan = Data().categories.appendNewMoneyObject(
      Category(id: -1, name: 'House:USA:Bills', type: CategoryType.expense),
      fireNotification: false,
    ) as Category;
    add(checking, house, -10);
    add(checking, orphan, -5);

    final SankeyData data = build2024();
    expect(names(data.expenses), <String>['House']);
    expect(data.expenses.single.value, -15);
    expect(data.expenses.single.canDrillDown, isTrue);
  });

  test('shows uncategorized money and how much of the money moved is categorized', () {
    final Account checking = account(AccountType.checking);
    add(checking, category('Salary', CategoryType.income), 300);
    add(checking, null, -100);

    final SankeyData data = build2024();
    expect(data.expenses.single.kind, SankeyEntryKind.uncategorized);
    expect(data.expenses.single.value, -100);
    expect(data.categorizedRatio, 0.75);
  });

  test('gives the savings rate and the account groups the saved money went to', () {
    final Account checking = account(AccountType.checking);
    final Account brokerage = account(AccountType.investment, 'Brokerage');
    add(checking, category('Salary', CategoryType.income), 1000);
    add(checking, category('Rent', CategoryType.expense), -600);
    add(checking, null, -300, isTransfer: true);
    add(brokerage, null, 300, isTransfer: true);
    add(checking, null, -50, isTransfer: true);

    final SankeyData data = build2024();
    expect(data.savedTotal.value, 400);
    expect(data.savedTotal.share, 0.4);
    final Map<String, double> destinations = <String, double>{
      for (final SanKeyEntry e in data.destinations) e.name: e.value,
    };
    expect(destinations, <String, double>{
      AppL10n.tr(AppTranslationKeys.investments): 300,
      AppL10n.tr(AppTranslationKeys.sankeyBankAndCash): 50,
      AppL10n.tr(AppTranslationKeys.sankeyUntrackedTransfers): 50,
    });
  });

  test('compares the monthly average with the previous period of the same length', () {
    final Account checking = account(AccountType.checking);
    final Category rent = category('Rent', CategoryType.expense);
    add(checking, rent, -100, date: DateTime(2023, 1, 15));
    add(checking, rent, -150, date: DateTime(2024, 1, 15));

    expect(build2024().expenses.single.change, 0.5);
  });

  test('folds the categories under 1% of their side into one node', () {
    final Account checking = account(AccountType.checking);
    add(checking, category('Big', CategoryType.expense), -1000);
    add(checking, category('Tiny', CategoryType.expense), -5);
    add(checking, category('Small', CategoryType.expense), -3);

    final SankeyData data = build2024();
    expect(data.expenses.map((SanKeyEntry e) => e.kind), <SankeyEntryKind>[
      SankeyEntryKind.category,
      SankeyEntryKind.other,
    ]);
    expect(data.expenses.last.value, -8);
    expect(names(data.expenses.last.breakdown), <String>['Tiny', 'Small']);
  });

  test('averages the amounts per year and per month of the period', () {
    final Account checking = account(AccountType.checking);
    final Category salary = category('Salary', CategoryType.income);
    add(checking, salary, 1200, date: DateTime(2024));
    add(checking, salary, 1200, date: DateTime(2024, 12));

    expect(build2024(averaging: SankeyAveraging.perMonth).incomes.single.value, 200);
    expect(build2024(averaging: SankeyAveraging.perYear).incomes.single.value, 2400);
  });

  test('drills into a category branch one level deeper, without savings destinations', () {
    final Account checking = account(AccountType.checking);
    final Category house = category('House', CategoryType.expense);
    add(checking, category('Salary', CategoryType.income), 100);
    add(checking, house, -5);
    add(checking, category('Repairs', CategoryType.expense, house), -10);
    add(checking, category('Tax', CategoryType.expense, house), -20);

    final SankeyData data = build2024(drillPath: 'House');
    expect(names(data.expenses), <String>['Tax', 'Repairs', 'House']);
    expect(data.expenses.first.path, 'House:Tax');
    expect(data.incomes, isEmpty);
    expect(data.destinations, isEmpty);
  });
}
