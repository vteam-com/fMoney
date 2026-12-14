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

      final List<BookkeepingSuggestion> found = findBookkeepingSuggestions(Data());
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

      final BookkeepingSuggestion car = findBookkeepingSuggestions(Data()).single;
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

      expect(findBookkeepingSuggestions(Data()), isEmpty);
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

      expect(findBookkeepingSuggestions(Data()).single.transactions, <Transaction>[payout]);
    });

    test('finds nothing without income or expenses to compare with', () {
      expect(findBookkeepingSuggestions(Data()), isEmpty);
    });

    test('moving them to an account turns them into transfers to it, as pending edits', () {
      final Account checking = account('Checking');
      addMonthlySalary(checking);
      final Category house = category('House', CategoryType.expense);
      final Transaction purchase = add(checking, house, -300000, DateTime(2024, 3, 10));
      final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(Data()).single;

      final Account asset = addAccountForSuggestion(Data(), name: 'House', type: AccountType.asset, currency: 'USD');
      expect(moveTransactionsToAccount(suggestion.transactions, asset, Data()), 1);

      expect(purchase.isTransfer, isTrue);
      final List<Transaction> inAsset = Data().transactions
          .iterableList()
          .where((Transaction t) => t.fieldAccountId.value == asset.uniqueId)
          .toList();
      expect(inAsset.single.fieldAmount.value.asDouble(), 300000);
      expect(asset.fieldType.value, AccountType.asset);
      expect(findBookkeepingSuggestions(Data()), isEmpty);
    });
    test('moving them to the account they are in moves nothing, and says so', () {
      final Account checking = account('Checking');
      addMonthlySalary(checking);
      final Category house = category('House', CategoryType.expense);
      final Transaction purchase = add(checking, house, -300000, DateTime(2024, 3, 10));

      expect(moveTransactionsToAccount(<Transaction>[purchase], checking, Data()), 0);
      expect(purchase.isTransfer, isFalse);
    });
  });

  group('unlinked transfers', () {
    test('pairs the two sides of a transfer and does not report them again as a wealth movement', () {
      final Account checking = account('Checking');
      final Account savings = account('Savings', AccountType.savings);
      addMonthlySalary(checking);
      final Transaction sent = add(checking, category('Investing', CategoryType.expense), -50000, DateTime(2024, 6, 3));
      final Transaction received = add(savings, null, 50000, DateTime(2024, 6, 4));

      final BookkeepingSuggestion transfer = findBookkeepingSuggestions(Data()).single;
      expect(transfer.kind, SuggestionKind.unlinkedTransfer);
      expect(transfer.subject, 'Checking → Savings');
      expect(transfer.pairs, hasLength(1));
      expect(transfer.amount, 50000);

      expect(linkTransferPairs(transfer.pairs, Data()), 1);
      expect(sent.isTransfer, isTrue);
      expect(received.isTransfer, isTrue);
      expect(findBookkeepingSuggestions(Data()), isEmpty);
    });
  });

  test('a suggestion keeps its key while it covers the same transactions', () {
    final Account checking = account('Checking');
    addMonthlySalary(checking);
    final Category house = category('House', CategoryType.expense);
    add(checking, house, -300000, DateTime(2024, 3, 10));
    final String key = findBookkeepingSuggestions(Data()).single.key;

    expect(findBookkeepingSuggestions(Data()).single.key, key);
    add(checking, house, -200000, DateTime(2024, 9, 10));
    expect(findBookkeepingSuggestions(Data()).single.key, isNot(key));
  });

  test('suggests the usual category of the payee for uncategorized transactions, and applies it', () {
    final Account checking = account('Checking');
    final Category food = category('Food', CategoryType.expense);
    createTestTransaction(checking, 'Grocer', category: food).fieldAmount.value.setAmount(-50);
    final Transaction uncategorized = createTestTransaction(checking, 'Grocer')..fieldAmount.value.setAmount(-40);
    Data().updateAll();

    final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(Data()).single;
    expect(suggestion.kind, SuggestionKind.uncategorized);
    expect(suggestion.subject, 'Food');
    expect(suggestion.transactions, <Transaction>[uncategorized]);

    applyCategory(suggestion.transactions, suggestion.suggestedCategory!, Data());
    expect(uncategorized.fieldCategoryId.value, food.uniqueId);
    expect(findBookkeepingSuggestions(Data()), isEmpty);
  });

  test('attaches a category named with a full path to its parent, creating the parent', () {
    final Account checking = account('Checking');
    final Category bills = Data().categories.appendNewMoneyObject(
      Category(id: -1, name: 'House:Bills', type: CategoryType.expense),
      fireNotification: false,
    );
    add(checking, bills, -80, DateTime(2024, 2));

    final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(Data()).single;
    expect(suggestion.kind, SuggestionKind.parentlessCategory);
    expect(suggestion.categories, <Category>[bills]);

    attachToParents(suggestion.categories, Data());
    final Category house = Data().categories.getByName('House')!;
    expect(bills.fieldParentId.value, house.uniqueId);
    expect(bills.fieldName.value, 'House:Bills');
    expect(house.fieldType.value, CategoryType.expense);
    expect(findBookkeepingSuggestions(Data()), isEmpty);
  });

  test('types untyped categories from their parent, or from where their money goes', () {
    final Account checking = account('Checking');
    final Category misc = category('Misc', CategoryType.none);
    final Category car = category('Car', CategoryType.expense);
    final Category wash = Data().categories.addNewCategory(
      name: 'Wash',
      type: CategoryType.none,
      parentId: car.uniqueId,
    );
    add(checking, misc, 100, DateTime(2024, 2));
    add(checking, misc, -30, DateTime(2024, 3));
    add(checking, wash, 20, DateTime(2024, 4));

    final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(Data()).single;
    expect(suggestion.kind, SuggestionKind.untypedCategory);
    expect(suggestion.severity, SuggestionSeverity.warning);
    expect(suggestion.suggestedTypes, <int, CategoryType>{
      misc.uniqueId: CategoryType.income,
      wash.uniqueId: CategoryType.expense,
    });

    applyCategoryTypes(suggestion.categories, suggestion.suggestedTypes, Data());
    expect(misc.fieldType.value, CategoryType.income);
    expect(wash.fieldType.value, CategoryType.expense);
    expect(findBookkeepingSuggestions(Data()), isEmpty);
  });

  test('turns a transfer whose other side is missing into a regular transaction', () {
    final Account checking = account('Checking');
    final Transaction broken = add(checking, null, -75, DateTime(2024, 5))..fieldTransfer.value = 9999;

    final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(Data()).single;
    expect(suggestion.kind, SuggestionKind.danglingTransfer);
    expect(suggestion.transactions, <Transaction>[broken]);

    makeRegularTransactions(suggestion.transactions, Data());
    expect(broken.isTransfer, isFalse);
    expect(broken.fieldAmount.value.asDouble(), -75);
    expect(findBookkeepingSuggestions(Data()), isEmpty);
  });
}
