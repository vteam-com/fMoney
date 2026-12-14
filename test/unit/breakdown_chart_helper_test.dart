import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/widgets/sankey/sankey_painter_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Names of [entries], in order.
  List<String> names(List<PairXYY> entries) => entries.map((PairXYY e) => e.xText).toList();

  /// Name and amount of each of [entries], to compare in one expect.
  Map<String, num> sums(List<PairXYY> entries) => <String, num>{for (final PairXYY e in entries) e.xText: e.yValue1};

  test('splits a breakdown by sign, largest amount first', () {
    final List<PairXYY> list = <PairXYY>[PairXYY('Rent', -900), PairXYY('Salary', 3000), PairXYY('Food', -400)];

    expect(names(breakdownSide(list, 1).entries), <String>['Salary']);
    expect(names(breakdownSide(list, -1).entries), <String>['Rent', 'Food']);
    expect(breakdownSide(list, -1).folded, isFalse);
  });

  test('folds the smallest entries past the eighth into one "Other" entry', () {
    final List<PairXYY> list = <PairXYY>[for (int i = 1; i <= 10; i++) PairXYY('Item $i', i * 10)];

    final BreakdownSide side = breakdownSide(list, 1);
    expect(side.entries.length, breakdownMaxEntries);
    expect(side.folded, isTrue);
    expect(side.entries.first.xText, 'Item 10');
    expect(side.entries.last.xText, 'Other (3)');
    expect(side.entries.last.yValue1, 10 + 20 + 30);
  });

  test('measures, orders and names the entries of a breakdown whatever their sign', () {
    final List<PairXYY> list = <PairXYY>[PairXYY('Card', -500), PairXYY('Cash', 200), PairXYY('Car', 900)];

    expect(breakdownRoom(list), 1600);
    expect(names(list..sort(breakdownByLargest)), <String>['Car', 'Card', 'Cash']);
    expect(breakdownOtherName(3), 'Other (3)');
    expect(breakdownIsOther(breakdownAll(<PairXYY>[for (int i = 1; i <= 10; i++) PairXYY('$i', -i)]), 7), isTrue);
    expect(breakdownIsOther((entries: list, folded: false), 2), isFalse);
    expect(
      sums(sumAmountsByName(list, (PairXYY e) => e.xText.substring(0, 2), (PairXYY e) => e.yValue1 * 2)),
      <String, num>{
        'Ca': 1200,
      },
    );
  });

  test('a Sankey of both signs shows money in, money out and the net amount', () {
    final SankeyData data = breakdownSankeyData(<PairXYY>[PairXYY('Salary', 3000), PairXYY('Rent', -1000)]);

    expect(data.incomeTotal.name, 'Money in');
    expect(data.expenseTotal.value, -1000);
    expect(data.savedTotal.value, 2000);
    expect(data.expenses.single.share, 1);
  });

  test('a Sankey of one sign has a single total and no net amount', () {
    final SankeyData data = breakdownSankeyData(<PairXYY>[PairXYY('Checking', 300), PairXYY('Savings', 100)]);

    expect(data.incomeTotal.name, 'Total');
    expect(data.incomes.map((SanKeyEntry e) => e.share), <double>[0.75, 0.25]);
    expect(data.expenses, isEmpty);
    expect(data.savedTotal.value, 0);
  });

  test('sums transactions by name, by top-level category or with another amount', () {
    resetTestData();
    final Account checking = createTestAccount();
    final Category house = Data().categories.addNewCategory(name: 'House', type: CategoryType.expense);
    final Category repairs = Data().categories.addNewCategory(
      name: 'Repairs',
      type: CategoryType.expense,
      parentId: house.uniqueId,
    );
    final List<Transaction> transactions = <Transaction>[
      createTestTransaction(checking, 'Roofer', category: repairs)..fieldAmount.value.setAmount(-300),
      createTestTransaction(checking, 'Bank', category: house)..fieldAmount.value.setAmount(-1000),
      createTestTransaction(checking, 'Roofer', category: repairs)..fieldAmount.value.setAmount(-200),
    ];

    final List<PairXYY> byTop = sumByName(transactions, topCategoryNameOf);
    expect(byTop.single.xText, 'House');
    expect(byTop.single.yValue1, -1500);

    final List<PairXYY> byPayee = sumByName(transactions, (Transaction t) => t.payeeName, amountOf: (_) => 1);
    expect(names(byPayee), <String>['Roofer', 'Bank']);
    expect(byPayee.first.yValue1, 2);
    Data().clearExistingData();
  });
}
