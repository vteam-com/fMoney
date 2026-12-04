import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  setUp(resetTestData);
  tearDown(() => Data().clearExistingData());

  /// Creates an account named [name] of [type].
  Account account(String name, [AccountType type = AccountType.checking]) =>
      createTestAccount(name)..fieldType.value = type;

  /// Creates a top-level category named [name] of [type].
  Category category(String name, CategoryType type) => Data().categories.addNewCategory(name: name, type: type);

  /// Adds a transaction of [amount] in [category] to [to] on [date].
  Transaction add(Account to, Category? category, double amount, DateTime date) =>
      createTestTransaction(to, 'Payee', category: category)
        ..fieldAmount.value.setAmount(amount)
        ..fieldDateTime.value = date;

  /// Adds a salary of 1,000 on the first of each month of 2024 to [to].
  void addMonthlySalary(Account to) {
    final Category salary = category('Salary', CategoryType.income);
    for (int month = 1; month <= 12; month++) {
      add(to, salary, 1000, DateTime(2024, month));
    }
  }

  group('wealth movements', () {
    test('flags the large amounts of a category with money both in and out as a warning', () {
      final Account checking = account('Checking');
      addMonthlySalary(checking);
      final Category house = category('House', CategoryType.expense);
      add(checking, house, -300000, DateTime(2024, 3, 10));
      add(checking, house, 350000, DateTime(2024, 11, 5));
      add(checking, house, -200, DateTime(2024, 4, 2));

      final List<BookkeepingSuggestion> found = findBookkeepingSuggestions();
      expect(found, hasLength(1));
      final BookkeepingSuggestion house1 = found.single;
      expect(house1.kind, SuggestionKind.wealthMovement);
      expect(house1.severity, SuggestionSeverity.warning);
      expect(house1.subject, 'House');
      expect(house1.transactions.map((Transaction t) => t.fieldAmount.value.asDouble()), <double>[-300000, 350000]);
      expect(house1.amount, 650000);
      expect(house1.suggestedAccountType, AccountType.asset);
      expect(house1.suggestedAccount, isNull);
    });

    test('suggests a loan account when the money came in first, and an existing matching account', () {
      final Account checking = account('Checking');
      addMonthlySalary(checking);
      final Account carLoan = account('Car loan', AccountType.loan);
      add(checking, category('Car', CategoryType.income), 25000, DateTime(2024, 2));

      final BookkeepingSuggestion car = findBookkeepingSuggestions().single;
      expect(car.severity, SuggestionSeverity.suggestion);
      expect(car.suggestedAccountType, AccountType.loan);
      expect(car.suggestedAccount, same(carLoan));
    });

    test('skips large amounts that recur with the same payee every year, such as income tax', () {
      final Account checking = account('Checking');
      addMonthlySalary(checking);
      final Category tax = category('Taxes', CategoryType.expense);
      for (int year = 2021; year <= 2024; year++) {
        createTestTransaction(checking, 'IRS', category: tax)
          ..fieldAmount.value.setAmount(-60000)
          ..fieldDateTime.value = DateTime(year, 4, 15);
      }

      expect(findBookkeepingSuggestions(), isEmpty);
    });

    test('still flags a loan paid out once by the bank it is repaid to every month', () {
      final Account checking = account('Checking');
      addMonthlySalary(checking);
      final Category loan = category('Loan', CategoryType.income);
      final Transaction payout = createTestTransaction(checking, 'Bank', category: loan)
        ..fieldAmount.value.setAmount(40000)
        ..fieldDateTime.value = DateTime(2021, 1, 5);
      for (int year = 2021; year <= 2024; year++) {
        createTestTransaction(checking, 'Bank', category: loan)
          ..fieldAmount.value.setAmount(-900)
          ..fieldDateTime.value = DateTime(year, 6);
      }

      expect(findBookkeepingSuggestions().single.transactions, <Transaction>[payout]);
    });

    test('finds nothing without income or expenses to compare with', () {
      expect(findBookkeepingSuggestions(), isEmpty);
    });

    test('moving them to an account turns them into transfers to it, as pending edits', () {
      final Account checking = account('Checking');
      addMonthlySalary(checking);
      final Category house = category('House', CategoryType.expense);
      final Transaction purchase = add(checking, house, -300000, DateTime(2024, 3, 10));
      final BookkeepingSuggestion suggestion = findBookkeepingSuggestions().single;

      final Account asset = addAccountForSuggestion(name: 'House', type: AccountType.asset, currency: 'USD');
      moveTransactionsToAccount(suggestion.transactions, asset);

      expect(purchase.isTransfer, isTrue);
      final List<Transaction> inAsset = Data().transactions
          .iterableList()
          .where((Transaction t) => t.fieldAccountId.value == asset.uniqueId)
          .toList();
      expect(inAsset.single.fieldAmount.value.asDouble(), 300000);
      expect(asset.fieldType.value, AccountType.asset);
      expect(findBookkeepingSuggestions(), isEmpty);
    });
  });

  group('unlinked transfers', () {
    test('pairs the two sides of a transfer and does not report them again as a wealth movement', () {
      final Account checking = account('Checking');
      final Account savings = account('Savings', AccountType.savings);
      addMonthlySalary(checking);
      final Transaction sent = add(checking, category('Investing', CategoryType.expense), -50000, DateTime(2024, 6, 3));
      final Transaction received = add(savings, null, 50000, DateTime(2024, 6, 4));

      final BookkeepingSuggestion transfer = findBookkeepingSuggestions().single;
      expect(transfer.kind, SuggestionKind.unlinkedTransfer);
      expect(transfer.subject, 'Checking → Savings');
      expect(transfer.pairs, hasLength(1));
      expect(transfer.amount, 50000);

      expect(linkTransferPairs(transfer.pairs), 1);
      expect(sent.isTransfer, isTrue);
      expect(received.isTransfer, isTrue);
      expect(findBookkeepingSuggestions(), isEmpty);
    });
  });

  test('a suggestion keeps its key while it covers the same transactions', () {
    final Account checking = account('Checking');
    addMonthlySalary(checking);
    final Category house = category('House', CategoryType.expense);
    add(checking, house, -300000, DateTime(2024, 3, 10));
    final String key = findBookkeepingSuggestions().single.key;

    expect(findBookkeepingSuggestions().single.key, key);
    add(checking, house, -200000, DateTime(2024, 9, 10));
    expect(findBookkeepingSuggestions().single.key, isNot(key));
  });
}
