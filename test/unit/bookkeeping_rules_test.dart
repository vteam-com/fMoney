import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_destination_rules_helper.dart';
import 'package:money/shared/presentation/services/money_data_io_service.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  setUp(resetTestData);
  tearDown(() => Data().clearExistingData());

  /// Creates an open account named [name] of [type].
  Account account(String name, [AccountType type = AccountType.checking]) => createTestAccount(name)
    ..fieldType.value = type
    ..isOpen = true;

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

  group('usual transfers', () {
    /// Records [count] monthly payments of [amount] from [from] as transfers to [to], with [memo] as their memo, from
    /// January of [year]; the transfers clear their payee, as fMoney's own transfers do.
    void addTransfers(Account from, Account to, String memo, int count, {double amount = -100, int year = 2023}) {
      for (int month = 1; month <= count; month++) {
        final Transaction payment = add(from, null, amount, DateTime(year, month, 5))..fieldMemo.value = memo;
        Data().makeTransferLinkage(transactionSource: payment, destinationAccount: to);
      }
    }

    /// Adds an uncategorized payment of [amount] from [from] on [date], paid to [payee].
    Transaction addPayment(Account from, String payee, DateTime date, {double amount = -100}) =>
        createTestTransaction(from, payee, amount: amount, date: date);

    test('flags the uncategorized payments of a payee whose payments were transfers to one account', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      addTransfers(checking, card, 'VISA  Classic Bill', 3);
      final Transaction july = addPayment(checking, 'VISA CLASSIC BILL', DateTime(2024, 7, 5));
      final Transaction june = addPayment(checking, 'VISA CLASSIC BILL', DateTime(2024, 6, 5), amount: -80);

      final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(Data()).single;
      expect(suggestion.kind, SuggestionKind.usualTransfer);
      expect(suggestion.severity, SuggestionSeverity.suggestion);
      expect(suggestion.subject, 'VISA CLASSIC BILL → Card');
      expect(suggestion.transactions, <Transaction>[june, july]);
      expect(suggestion.amount, 180);
      expect(suggestion.accounts, <Account>[card]);
      expect(suggestion.suggestedAccount, card);

      expect(moveTransactionsToAccount(suggestion.transactions, card, Data()), 2);
      expect(july.isTransfer, isTrue);
      expect(july.relatedAccount, card);
      expect(findBookkeepingSuggestions(Data()), isEmpty);
    });

    test('links a payment to the closest one the card recorded days apart, rather than add another', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      addTransfers(checking, card, 'Autopay', 3);
      final Transaction payment = addPayment(checking, 'Autopay', DateTime(2024, 1, 16), amount: -160.43);
      final Transaction farther = addPayment(card, 'Payment', DateTime(2024, 1, 8), amount: 160.43);
      final Transaction received = addPayment(card, 'Payment', DateTime(2024, 1, 12), amount: 160.43);
      final int count = Data().getTransactions().length;

      expect(findOtherSideOf(payment, card, Data()), received);
      expect(moveTransactionsToAccount(<Transaction>[payment], card, Data()), 1);
      expect(payment.fieldTransfer.value, received.uniqueId);
      expect(received.fieldTransfer.value, payment.uniqueId);
      expect(received.fieldDateTime.value, DateTime(2024, 1, 12));
      expect(farther.isTransfer, isFalse);
      expect(Data().getTransactions(), hasLength(count));
    });

    test('adds the other side when the same amount is too far apart to be the same payment', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      final Transaction payment = addPayment(checking, 'Autopay', DateTime(2024, 1, 16));
      final Transaction other = addPayment(card, 'Payment', DateTime(2024, 1, 5), amount: 100);

      expect(findOtherSideOf(payment, card, Data()), isNull);
      expect(moveTransactionsToAccount(<Transaction>[payment], card, Data()), 1);
      expect(payment.relatedAccount, card);
      expect(other.isTransfer, isFalse);
    });

    test('does not take an investment trade of the account for the other side', () {
      final Account checking = account('Checking');
      final Account broker = account('Broker', AccountType.investment);
      final Transaction received = addPayment(checking, 'Autopay', DateTime(2024, 1, 16), amount: 100);
      final Transaction trade = addPayment(broker, 'Money market', DateTime(2024, 1, 16));
      Data().investments.appendMoneyObject(
        Investment(id: trade.uniqueId, security: 1, unitPrice: 1, units: 100, investmentType: 0, tradeType: 0),
      );

      expect(findOtherSideOf(received, broker, Data()), isNull);
    });

    test('lists every account the transfers went to, most used first, and suggests none of them', () {
      final Account checking = account('Checking');
      final Account first = account('First card', AccountType.credit);
      final Account second = account('Second card', AccountType.credit);
      addTransfers(checking, second, 'Card bill', 2);
      addTransfers(checking, first, 'Card bill', 3);
      addPayment(checking, 'Card bill', DateTime(2024, 8, 5));

      final BookkeepingSuggestion suggestion = findUsualTransfers(Data().getTransactions().toList()).single;
      expect(suggestion.accounts, <Account>[first, second]);
      expect(suggestion.suggestedAccount, isNull);
      expect(suggestion.subject, 'Card bill → First card, Second card');
    });

    test('sends each payment to the card whose transfers surround it, and leaves the rest to pick', () {
      final Account checking = account('Checking');
      final Account oldCard = account('Old card', AccountType.credit);
      final Account newCard = account('New card', AccountType.credit);
      addTransfers(checking, oldCard, 'Card bill', 3);
      addTransfers(checking, newCard, 'Card bill', 3, year: 2024);
      // Between two transfers to the old card
      final Transaction early = addPayment(checking, 'Card bill', DateTime(2023, 2, 20));
      // Between the last transfer to the old card and the first to the new one
      final Transaction between = addPayment(checking, 'Card bill', DateTime(2023, 6, 5));
      // Between two transfers to the new card, and after the last three, all to it
      final Transaction recent = addPayment(checking, 'Card bill', DateTime(2024, 2, 20));
      final Transaction latest = addPayment(checking, 'Card bill', DateTime(2024, 8, 5));

      final List<BookkeepingSuggestion> found = findUsualTransfers(Data().getTransactions().toList());
      expect(found.map((BookkeepingSuggestion s) => s.subject), <String>[
        'Card bill → Old card',
        'Card bill → Old card, New card',
        'Card bill → New card',
      ]);
      expect(found[0].transactions, <Transaction>[early]);
      expect(found[0].suggestedAccount, oldCard);
      expect(found[0].accounts, <Account>[oldCard, newCard]);
      expect(found[1].transactions, <Transaction>[between]);
      expect(found[1].suggestedAccount, isNull);
      expect(found[2].transactions, <Transaction>[recent, latest]);
      expect(found[2].suggestedAccount, newCard);
      expect(found[2].accounts, <Account>[newCard, oldCard]);
    });

    test('sends a payment to the only card that received its amount within days', () {
      final Account checking = account('Checking');
      final Account first = account('First card', AccountType.credit);
      final Account second = account('Second card', AccountType.credit);
      addTransfers(checking, first, 'Card bill', 3);
      addTransfers(checking, second, 'Card bill', 3);
      final Transaction payment = addPayment(checking, 'Card bill', DateTime(2024, 8, 5), amount: -250);
      createTestTransaction(second, 'Payment received', amount: 250, date: DateTime(2024, 8, 8));
      // The same amount received weeks later is another payment
      createTestTransaction(first, 'Payment received', amount: 250, date: DateTime(2024, 9, 20));

      final BookkeepingSuggestion suggestion = findUsualTransfers(Data().getTransactions().toList()).single;
      expect(suggestion.transactions, <Transaction>[payment]);
      expect(suggestion.suggestedAccount, second);
      expect(suggestion.subject, 'Card bill → Second card');
    });

    test('sends each of two same-day bills to the card whose statement it pays in full', () {
      final Account checking = account('Checking');
      final Account nancy = account('Nancy card', AccountType.credit);
      final Account jp = account('JP card', AccountType.credit);
      addTransfers(checking, nancy, 'Card bill', 3);
      addTransfers(checking, jp, 'Card bill', 3);
      // Each card's charges of September, plus one of October left for the next statement
      for (final (Account card, double amount, DateTime date) charge in <(Account, double, DateTime)>[
        (nancy, -500, DateTime(2024, 9, 10)),
        (nancy, -862.02, DateTime(2024, 9, 25)),
        (nancy, -40, DateTime(2024, 10, 5)),
        (jp, -2000, DateTime(2024, 9, 12)),
        (jp, -369.73, DateTime(2024, 9, 28)),
      ]) {
        createTestTransaction(charge.$1, 'Shop', amount: charge.$2, date: charge.$3);
      }
      final Transaction nancyBill = addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -1362.02);
      final Transaction jpBill = addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -2369.73);
      // Pays neither card's statement, and the dates cannot tell
      final Transaction other = addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -123.45);

      final List<BookkeepingSuggestion> found = findUsualTransfers(Data().getTransactions().toList());
      expect(found.map((BookkeepingSuggestion s) => s.suggestedAccount), <Account?>[nancy, jp, null]);
      expect(found.map((BookkeepingSuggestion s) => s.transactions.single), <Transaction>[nancyBill, jpBill, other]);
    });

    /// Records past bills to two cards, then charges of [days] of April 2025 on JP's card, the two of the first day
    /// before and after its statement of March closed, and two bills of April 30: JP's, of 50 plus 10 per later day,
    /// then Nancy's, of 900. Returns the accounts suggested for them.
    List<Account?> suggestedForSplitDay(Account jp, Account nancy, List<int> days) {
      final Account checking = account('Checking');
      addTransfers(checking, nancy, 'Card bill', 3);
      addTransfers(checking, jp, 'Card bill', 3);
      createTestTransaction(jp, 'Shop', amount: -33, date: DateTime(2025, 4, days.first));
      createTestTransaction(jp, 'Shop', amount: -50, date: DateTime(2025, 4, days.first));
      for (final int day in days.skip(1)) {
        createTestTransaction(jp, 'Shop', amount: -10, date: DateTime(2025, 4, day));
      }
      addPayment(checking, 'Card bill', DateTime(2025, 4, 30), amount: -50.0 - 10 * (days.length - 1));
      addPayment(checking, 'Card bill', DateTime(2025, 4, 30), amount: -900);
      return findUsualTransfers(
        Data().getTransactions().toList(),
      ).map((BookkeepingSuggestion s) => s.suggestedAccount).toList();
    }

    test('tells the card of a statement that opened in the middle of a day, and so the other bill of the day', () {
      final Account jp = account('JP card', AccountType.credit);
      final Account nancy = account('Nancy card', AccountType.credit);

      expect(suggestedForSplitDay(jp, nancy, <int>[1, 10, 20]), <Account?>[jp, nancy]);
    });

    test('does not split a day of a few days of charges, whose sum may fit by chance', () {
      final Account jp = account('JP card', AccountType.credit);
      final Account nancy = account('Nancy card', AccountType.credit);

      expect(suggestedForSplitDay(jp, nancy, <int>[1, 2, 3]), <Account?>[null]);
    });

    test('sends the other of two same-day bills to the card the first one did not pay', () {
      final Account checking = account('Checking');
      final Account nancy = account('Nancy card', AccountType.credit);
      final Account jp = account('JP card', AccountType.credit);
      addTransfers(checking, nancy, 'Card bill', 3);
      addTransfers(checking, jp, 'Card bill', 3);
      // Recent transfers all went to JP's card, so the dates would send both bills there
      addTransfers(checking, jp, 'Card bill', 3, year: 2024);
      createTestTransaction(jp, 'Shop', amount: -723.26, date: DateTime(2024, 9, 10));
      // Nancy's card holds no charges to match: her bill is the one JP's statement leaves
      final Transaction jpBill = addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -723.26);
      final Transaction nancyBill = addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -2854.25);

      final List<BookkeepingSuggestion> found = findUsualTransfers(Data().getTransactions().toList());
      expect(found.map((BookkeepingSuggestion s) => s.suggestedAccount), <Account?>[jp, nancy]);
      expect(found.map((BookkeepingSuggestion s) => s.transactions.single), <Transaction>[jpBill, nancyBill]);
    });

    test('leaves two same-day bills that nothing tells apart to pick', () {
      final Account checking = account('Checking');
      final Account nancy = account('Nancy card', AccountType.credit);
      final Account jp = account('JP card', AccountType.credit);
      addTransfers(checking, nancy, 'Card bill', 3);
      addTransfers(checking, jp, 'Card bill', 3, year: 2024);
      addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -10);
      addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -20);

      final BookkeepingSuggestion suggestion = findUsualTransfers(Data().getTransactions().toList()).single;
      expect(suggestion.suggestedAccount, isNull);
      expect(suggestion.transactions, hasLength(2));
    });

    /// Records a payment of [amount] from [from] to [to] on [date], with [memo] as its memo, as a transfer.
    Transaction addTransferOn(Account from, Account to, String memo, double amount, DateTime date) {
      final Transaction payment = add(from, null, amount, date)..fieldMemo.value = memo;
      Data().makeTransferLinkage(transactionSource: payment, destinationAccount: to);
      return payment;
    }

    test('does not send two unexplained bills of one day to the one card left', () {
      final Account checking = account('Checking');
      final Account nancy = account('Nancy card', AccountType.credit);
      final Account jp = account('JP card', AccountType.credit);
      addTransfers(checking, nancy, 'Card bill', 3);
      addTransfers(checking, jp, 'Card bill', 3);
      addTransferOn(checking, jp, 'Card bill', -50, DateTime(2024, 10, 31));
      addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -10);
      addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -20);

      final BookkeepingSuggestion suggestion = findUsualTransfers(Data().getTransactions().toList()).single;
      expect(suggestion.suggestedAccount, isNull);
      expect(suggestion.transactions, hasLength(2));
    });

    test('skips a bill of the amount already transferred that day, a copy', () {
      final Account checking = account('Checking');
      final Account nancy = account('Nancy card', AccountType.credit);
      final Account jp = account('JP card', AccountType.credit);
      addTransfers(checking, nancy, 'Card bill', 3);
      addTransfers(checking, jp, 'Card bill', 3);
      addTransferOn(checking, jp, 'Card bill', -250, DateTime(2024, 10, 31));
      addPayment(checking, 'Card bill', DateTime(2024, 10, 31), amount: -250);

      expect(findUsualTransfers(Data().getTransactions().toList()), isEmpty);
    });

    test('skips the card side of a payment the bank already recorded as a transfer days before', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      addTransfers(card, checking, 'Payment', 3, amount: 100);
      addTransferOn(checking, card, 'Autopay', -2480.84, DateTime(2024, 2, 15));
      addPayment(card, 'Payment', DateTime(2024, 2, 23), amount: 2480.84);
      // The same amount weeks later is another payment
      final Transaction later = addPayment(card, 'Payment', DateTime(2024, 3, 23), amount: 2480.84);

      expect(findUsualTransfers(Data().getTransactions().toList()).single.transactions, <Transaction>[later]);
    });

    test('skips payments dated before the account they would go to was last reconciled', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      addTransfers(card, checking, 'Payment', 3, amount: 100);
      createTestTransaction(checking, 'Interest', amount: 1, date: DateTime(2024, 3, 31)).fieldStatus.value =
          TransactionStatus.reconciled;
      addPayment(card, 'Payment', DateTime(2024, 3, 31), amount: 250);
      final Transaction after = addPayment(card, 'Payment', DateTime(2024, 4), amount: 300);

      expect(findUsualTransfers(Data().getTransactions().toList()).single.transactions, <Transaction>[after]);
    });

    test('does not offer an account closed at a zero balance', () {
      final Account checking = account('Checking');
      final Account closed = account('Closed card', AccountType.credit);
      final Account card = account('Card', AccountType.credit);
      addTransfers(checking, closed, 'Card bill', 3);
      addTransfers(checking, closed, 'Old bill', 3);
      addTransfers(checking, card, 'Card bill', 1);
      createTestTransaction(closed, 'Shop', amount: -600, date: DateTime(2023));
      Data().updateAll();
      closed.isOpen = false;
      expect(closed.balance, 0);
      addPayment(checking, 'Card bill', DateTime(2024, 8, 5));
      addPayment(checking, 'Old bill', DateTime(2024, 8, 5));

      final BookkeepingSuggestion suggestion = findUsualTransfers(Data().getTransactions().toList()).single;
      expect(suggestion.accounts, <Account>[card]);
      expect(suggestion.subject, 'Card bill → Card');
    });

    test('among the cards a day left, the dates still tell', () {
      final Account checking = account('Checking');
      final Account usual = account('Usual card', AccountType.credit);
      final Account old = account('Old card', AccountType.credit);
      final Account other = account('Other card', AccountType.credit);
      addTransfers(checking, usual, 'Card bill', 3);
      addTransfers(checking, usual, 'Card bill', 3, year: 2024);
      addTransfers(checking, old, 'Card bill', 3, year: 2020);
      // The other card was paid that day, which leaves the usual and the old card; the dates around tell the usual one
      addTransferOn(checking, other, 'Card bill', -50, DateTime(2023, 6, 5));
      final Transaction payment = addPayment(checking, 'Card bill', DateTime(2023, 6, 5), amount: -75);

      final BookkeepingSuggestion suggestion = findUsualTransfers(Data().getTransactions().toList()).single;
      expect(suggestion.transactions, <Transaction>[payment]);
      expect(suggestion.suggestedAccount, usual);
    });

    test('payees sharing the memo their transfers had are listed apart, each under its own name', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      addTransfers(checking, card, 'autopay', 3);
      addPayment(checking, 'Visa Online', DateTime(2024, 8, 5)).fieldMemo.value = 'autopay';
      addPayment(checking, 'Amex Pay', DateTime(2024, 9, 5)).fieldMemo.value = 'autopay';

      expect(
        findUsualTransfers(Data().getTransactions().toList()).map((BookkeepingSuggestion s) => s.subject),
        <String>[
          'Visa Online → Card',
          'Amex Pay → Card',
        ],
      );
    });

    test('skips a payee usually categorized, though its memo is one the bank gives transfers too', () {
      const String bankMemo = 'PREAUTHORIZED DEBIT;Electronic Funds Transfer';
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      final Category insurance = category('Insurance', CategoryType.expense);
      addTransfers(checking, card, bankMemo, 3);
      createTestTransaction(checking, 'Insurer', category: insurance, amount: -505, date: DateTime(2023, 11));
      addPayment(checking, 'Insurer', DateTime(2024, 11, 2), amount: -558.08).fieldMemo.value = bankMemo;
      // A payee never categorized is still told by its memo
      final Transaction unknown = addPayment(checking, 'Visa Online', DateTime(2024, 11, 5))
        ..fieldMemo.value = bankMemo;

      expect(findUsualTransfers(Data().getTransactions().toList()).single.transactions, <Transaction>[unknown]);
    });

    test('flags payments filed in a category since, when they repeat the payee and amount of transfers', () {
      const String insurer = 'Insurer';
      final Account checking = account('Checking');
      final Account other = account('Other');
      final Account policy = account('Policy', AccountType.asset);
      final Category insurance = category('Insurance', CategoryType.expense);
      addTransfers(checking, policy, insurer, 3);

      /// Adds a payment of [amount] from [from] in month [month] of 2024, filed under insurance.
      Transaction addFiled(Account from, int month, {String payee = insurer, double amount = -100}) =>
          createTestTransaction(from, payee, category: insurance, amount: amount, date: DateTime(2024, month, 5));

      // More of them than transfers, as when the link was forgotten for years
      final List<Transaction> missed = <Transaction>[
        for (int month = 1; month <= 5; month++) addFiled(checking, month),
        // Not categorized yet: the same payment
        addPayment(checking, insurer, DateTime(2024, 6, 5)),
      ];
      // Another amount, another account, or only the memo in common: the category is trusted
      addFiled(checking, 7, amount: -505);
      addFiled(other, 7);
      addFiled(checking, 7, payee: 'Shop').fieldMemo.value = insurer;
      addFiled(checking, 7, payee: '').fieldMemo.value = insurer;

      final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(
        Data(),
      ).singleWhere((BookkeepingSuggestion s) => s.kind == SuggestionKind.usualTransfer);
      expect(suggestion.transactions, missed);
      expect(suggestion.suggestedAccount, policy);

      expect(moveTransactionsToAccount(suggestion.transactions, policy, Data()), missed.length);
      expect(findUsualTransfers(Data().getTransactions().toList()), isEmpty);
    });

    test('gives a converted payment, and its other side, the category its earlier transfers had', () {
      const String insurer = 'Insurer';
      final Account checking = account('Checking');
      final Account policy = account('Policy', AccountType.asset);
      final Category insurance = category('Insurance', CategoryType.expense);
      final Category savings = category('Savings', CategoryType.expense);

      /// Adds a payment to the insurer in month [month] of [year], filed under [filed].
      Transaction addFiled(int year, int month, Category? filed) =>
          createTestTransaction(checking, insurer, category: filed, amount: -100, date: DateTime(year, month, 5))
            ..fieldMemo.value = insurer;

      for (int month = 1; month <= 3; month++) {
        Data().makeTransferLinkage(transactionSource: addFiled(2023, month, savings), destinationAccount: policy);
      }
      // One earlier transfer filed otherwise does not outweigh the others
      Data().makeTransferLinkage(transactionSource: addFiled(2023, 4, insurance), destinationAccount: policy);
      // More payments than earlier transfers: those converted first do not change the category of the next
      final List<Transaction> missed = <Transaction>[
        for (int month = 1; month <= 6; month++) addFiled(2024, month, insurance),
      ];
      // The policy already holds the other side of the first, without a category
      final Transaction received = createTestTransaction(policy, 'Deposit', amount: 100, date: DateTime(2024, 1, 5));
      // Another payee has no earlier transfer: it keeps its category
      final Transaction other = createTestTransaction(checking, 'Shop', category: insurance, amount: -7);

      expect(moveTransactionsToAccount(<Transaction>[...missed, other], policy, Data()), missed.length + 1);
      expect(missed.first.fieldTransfer.value, received.uniqueId);
      for (final Transaction t in missed) {
        expect(t.category, savings);
        expect(Data().transactions.get(t.fieldTransfer.value)!.category, savings);
      }
      expect(other.category, insurance);
    });

    test('is reported once, as a transfer, even when the payee also has a usual category', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      addTransfers(checking, card, 'Card bill', 3);
      final Transaction payment = addPayment(checking, 'Card bill', DateTime(2024, 8, 5))
        ..possibleMatchingCategoryId = category('Bills', CategoryType.expense).uniqueId;

      final List<BookkeepingSuggestion> found = findBookkeepingSuggestions(Data());
      expect(found.map((BookkeepingSuggestion s) => s.kind), <SuggestionKind>[SuggestionKind.usualTransfer]);
      expect(found.single.transactions, <Transaction>[payment]);
    });

    test('skips payees with too few transfers, mostly categorized, or with transfers in another currency only', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      final Account euroCard = account('Euro card', AccountType.credit)..fieldCurrency.value = 'EUR';
      final Category groceries = category('Groceries', CategoryType.expense);
      // Too few transfers
      addTransfers(checking, card, 'Rare', 2);
      addPayment(checking, 'Rare', DateTime(2024, 8, 5));
      // As often categorized as transferred
      addTransfers(checking, card, 'Market', 3);
      for (int day = 1; day <= 3; day++) {
        createTestTransaction(checking, 'Market', category: groceries, amount: -20, date: DateTime(2024, 2, day));
      }
      addPayment(checking, 'Market', DateTime(2024, 8, 5), amount: -60);
      // Only ever transferred to an account in another currency
      addTransfers(checking, euroCard, 'Euro bill', 3);
      addPayment(checking, 'Euro bill', DateTime(2024, 8, 5));

      expect(findUsualTransfers(Data().getTransactions().toList()), isEmpty);
    });
  });

  group('misdirected transfers', () {
    /// Records a payment of [amount] from [from] to [to] on [date], with [memo] as its memo, as a transfer.
    Transaction addTransfer(Account from, Account to, String memo, double amount, DateTime date) {
      final Transaction payment = add(from, null, amount, date)..fieldMemo.value = memo;
      Data().makeTransferLinkage(transactionSource: payment, destinationAccount: to);
      return payment;
    }

    test('finds the bill recorded to the card whose statement it does not pay, and moves it to the other card', () {
      final Account checking = account('Checking');
      final Account nancy = account('Nancy card', AccountType.credit);
      final Account jp = account('JP card', AccountType.credit);
      // One bill to each card, every month
      for (int month = 1; month <= 3; month++) {
        addTransfer(checking, nancy, 'Card bill', -100, DateTime(2024, month, 5));
        addTransfer(checking, jp, 'Card bill', -200, DateTime(2024, month, 5));
      }
      createTestTransaction(jp, 'Shop', amount: -723.26, date: DateTime(2024, 9, 10));
      // Both bills of October went to JP's card; only one pays its statement
      final Transaction kept = addTransfer(checking, jp, 'Card bill', -723.26, DateTime(2024, 10, 31));
      final Transaction stray = addTransfer(checking, jp, 'Card bill', -2854.25, DateTime(2024, 10, 31));
      // Both of November went to JP's card too, but neither pays its statement: nothing tells which is Nancy's
      addTransfer(checking, jp, 'Card bill', -10, DateTime(2024, 11, 30));
      addTransfer(checking, jp, 'Card bill', -20, DateTime(2024, 11, 30));
      Data().updateAll();

      final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(
        Data(),
      ).singleWhere((BookkeepingSuggestion s) => s.kind == SuggestionKind.misdirectedTransfer);
      expect(suggestion.severity, SuggestionSeverity.warning);
      expect(suggestion.subject, 'Card bill: JP card → Nancy card');
      expect(suggestion.transactions, <Transaction>[stray]);
      expect(suggestion.amount, 2854.25);
      expect(suggestion.suggestedAccount, nancy);
      // the payment of the day that pays JP's statement stays, shown beside the one that moves
      expect(suggestion.keptPayments, <int, Transaction>{stray.uniqueId: kept});

      MoneyDataIO().capturePendingChanges(Data()).markSaved();
      redirectTransfers(suggestion.transactions, nancy, Data());
      expect(stray.relatedAccount, nancy);
      // only the side that moved is a pending change: the payment keeps every value it had
      expect(stray.mutation, MutationType.none);
      expect(stray.instanceOfTransfer!.relatedTransaction!.mutation, MutationType.changed);
      expect(findMisdirectedTransfers(Data().getTransactions().toList()), isEmpty);
    });
  });

  group('misdirected transfers, left alone', () {
    /// Records a payment of [amount] from [from] to [to] on [date] as a transfer with the memo "Card bill".
    Transaction bill(Account from, Account to, double amount, DateTime date) {
      final Transaction payment = add(from, null, amount, date)..fieldMemo.value = 'Card bill';
      Data().makeTransferLinkage(transactionSource: payment, destinationAccount: to);
      return payment;
    }

    /// Adds a bill to each of [nancy] and [jp] every month of early 2024 from [checking], a JP statement of 723.26,
    /// and its bill of October with a second one of [amount] to [jp] the same day, which it returns.
    Transaction addSecondBill(Account checking, Account nancy, Account jp, double amount) {
      for (int month = 1; month <= 3; month++) {
        bill(checking, nancy, -100, DateTime(2024, month, 5));
        bill(checking, jp, -200, DateTime(2024, month, 5));
      }
      createTestTransaction(jp, 'Shop', amount: -723.26, date: DateTime(2024, 9, 10));
      bill(checking, jp, -723.26, DateTime(2024, 10, 31));
      final Transaction second = bill(checking, jp, amount, DateTime(2024, 10, 31));
      Data().updateAll();
      return second;
    }

    test('flags a second bill that pays the other card\'s statement', () {
      final Account checking = account('Checking');
      final Account nancy = account('Nancy card', AccountType.credit);
      final Account jp = account('JP card', AccountType.credit);
      createTestTransaction(nancy, 'Shop', amount: -2854.25, date: DateTime(2024, 9, 20));
      final Transaction stray = addSecondBill(checking, nancy, jp, -2854.25);

      expect(findMisdirectedTransfers(Data().getTransactions().toList()).single.transactions, <Transaction>[stray]);
    });

    test('leaves an extra payment the other card\'s statement does not explain', () {
      final Account checking = account('Checking');
      final Account nancy = account('Nancy card', AccountType.credit);
      final Account jp = account('JP card', AccountType.credit);
      // Nancy's card has charges of its own, which the extra payment does not pay
      createTestTransaction(nancy, 'Shop', amount: -300, date: DateTime(2024, 9, 20));
      addSecondBill(checking, nancy, jp, -500);

      expect(findMisdirectedTransfers(Data().getTransactions().toList()), isEmpty);
    });

    test('leaves a transfer whose other side is reconciled', () {
      final Account checking = account('Checking');
      final Account nancy = account('Nancy card', AccountType.credit);
      final Account jp = account('JP card', AccountType.credit);
      final Transaction stray = addSecondBill(checking, nancy, jp, -2854.25);
      stray.instanceOfTransfer!.relatedTransaction!.fieldStatus.value = TransactionStatus.reconciled;

      expect(findMisdirectedTransfers(Data().getTransactions().toList()), isEmpty);
    });
  });

  group('missed card payments', () {
    /// Adds charges of [amounts] to [card] on the 3rd, 10th, ... of [month] 2024.
    void addCharges(Account card, int month, List<double> amounts) {
      for (int i = 0; i < amounts.length; i++) {
        add(card, null, amounts[i], DateTime(2024, month, 3 + i * 7));
      }
    }

    /// Adds an uncategorized payment of [amount] from [from] on [date], paid to [payee].
    Transaction pay(Account from, double amount, DateTime date, {String payee = 'AUTOPAY'}) =>
        createTestTransaction(from, payee, amount: amount, date: date);

    test('finds the autopays of a card recorded as spending, month after month, and records them on the card', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      addCharges(card, 1, <double>[-200, -300]);
      final Transaction january = pay(checking, -500, DateTime(2024, 2, 1));
      addCharges(card, 2, <double>[-100, -50]);
      // Only matches once January's payment counts: the card reads -650 without it
      final Transaction february = pay(checking, -150, DateTime(2024, 3, 1));
      pay(checking, -42, DateTime(2024, 3, 2)); // pays nothing

      final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(Data()).single;
      expect(suggestion.kind, SuggestionKind.cardPayment);
      expect(suggestion.severity, SuggestionSeverity.warning);
      expect(suggestion.subject, 'Card');
      expect(suggestion.transactions, <Transaction>[january, february]);
      expect(suggestion.suggestedAccount, card);
      expect(suggestion.amount, 650);

      expect(moveTransactionsToAccount(suggestion.transactions, card, Data()), 2);
      Data().recalculateBalances();
      expect(card.balance, moreOrLessEquals(0));
      // The statement rows now show when they were paid, as the info panel marks them
      final Transaction januaryClose = Data().getTransactions().firstWhere(
        (Transaction t) => t.fieldAccountId.value == card.uniqueId && t.fieldDateTime.value == DateTime(2024, 1, 10),
      );
      expect(januaryClose.fieldPaidOn.value, january.dateTimeAsString);
      expect(findBookkeepingSuggestions(Data()), isEmpty);
    });

    test('tells two cards paid by the same bill apart by their balances', () {
      final Account checking = account('Checking');
      final Account nancy = account('Card Nancy', AccountType.credit);
      final Account jp = account('Card JP', AccountType.credit);
      addCharges(nancy, 1, <double>[-120]);
      addCharges(jp, 1, <double>[-80, -5]);
      final Transaction forJp = pay(checking, -85, DateTime(2024, 2, 1), payee: 'VISA CLASSIC BILL');
      final Transaction forNancy = pay(checking, -120, DateTime(2024, 2, 1), payee: 'VISA CLASSIC BILL');

      final List<BookkeepingSuggestion> found = findMissedCardPayments(Data().getTransactions().toList(), Data());
      expect(
        <Account?, List<Transaction>>{for (final BookkeepingSuggestion s in found) s.suggestedAccount: s.transactions},
        <Account, List<Transaction>>{
          nancy: <Transaction>[forNancy],
          jp: <Transaction>[forJp],
        },
      );
    });

    test('skips categorized, ambiguous, already paid and late payments', () {
      final Account checking = account('Checking');
      final Account savings = account('Savings');
      final Account first = account('First card', AccountType.credit);
      final Account second = account('Second card', AccountType.credit);
      final Account third = account('Third card', AccountType.credit);
      // Categorized: chosen on purpose
      addCharges(first, 1, <double>[-70]);
      createTestTransaction(
        checking,
        'Shop',
        amount: -70,
        date: DateTime(2024, 2, 1),
        category: category('Shopping', CategoryType.expense),
      );
      // Two cards with the same balance: cannot tell which
      addCharges(second, 1, <double>[-33]);
      addCharges(third, 1, <double>[-33]);
      pay(checking, -33, DateTime(2024, 2, 1));
      // Already paid from savings: the debit in checking is a duplicate
      addCharges(first, 3, <double>[-90]);
      final Transaction paid = add(savings, null, -160, DateTime(2024, 4, 1));
      Data().makeTransferLinkage(transactionSource: paid, destinationAccount: first);
      pay(checking, -160, DateTime(2024, 4, 2));
      // More than the lookback after the statement
      addCharges(second, 6, <double>[-44]);
      pay(checking, -77, DateTime(2024, 9, 1));

      expect(findMissedCardPayments(Data().getTransactions().toList(), Data()), isEmpty);
    });

    test('leaves out the card rows of the payment day entered after it, which its statement cannot hold', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.creditLine);
      addCharges(card, 1, <double>[-100]);
      final Transaction payment = pay(checking, -150, DateTime(2024, 2, 1));
      // A charge of the payment's day, sorted after it: with it, the card's balance would read 150
      add(card, null, -50, DateTime(2024, 2, 1));

      expect(findMissedCardPayments(Data().getTransactions().toList(), Data()), isEmpty);

      // Entered before the payment, the same charge belongs to the statement it pays
      Data().deleteItems(<Transaction>[payment]);
      final Transaction later = pay(checking, -150, DateTime(2024, 2, 1));
      expect(findMissedCardPayments(Data().getTransactions().toList(), Data()).single.transactions, <Transaction>[
        later,
      ]);
    });

    test('is reported once, for its card, even when its payee was usually a transfer', () {
      final Account checking = account('Checking');
      final Account card = account('Card', AccountType.credit);
      for (int month = 1; month <= 3; month++) {
        final Transaction bill = add(checking, null, -10, DateTime(2023, month, 5))..fieldMemo.value = 'VISA BILL';
        Data().makeTransferLinkage(transactionSource: bill, destinationAccount: card);
        add(card, null, -10, DateTime(2023, month, 1));
      }
      addCharges(card, 1, <double>[-60]);
      pay(checking, -60, DateTime(2024, 2, 1), payee: 'VISA BILL');

      expect(findBookkeepingSuggestions(Data()).map((BookkeepingSuggestion s) => s.kind), <SuggestionKind>[
        SuggestionKind.cardPayment,
      ]);
    });
  });

  group('duplicate imports', () {
    /// Adds a charge of [amount] to [to] on [date] with the bank id [bankId].
    Transaction charge(Account to, double amount, DateTime date, String bankId, {bool isTransfer = false}) =>
        createTestTransaction(to, 'Shop', amount: amount, date: date, isTransfer: isTransfer)
          ..fieldFitid.value = bankId;

    test('flags the later of two imports with one bank id and amount, and deletes it as a pending edit', () {
      final Account card = account('Card', AccountType.credit);
      final Transaction original = charge(card, -20, DateTime(2024, 6, 1), 'A1');
      final Transaction copy = charge(card, -20, DateTime(2024, 6, 2), 'A1');
      // Two real charges of one amount on one day: the bank gave them two ids
      charge(card, -9, DateTime(2024, 6, 3), 'B1');
      charge(card, -9, DateTime(2024, 6, 3), 'B2');

      final BookkeepingSuggestion suggestion = findBookkeepingSuggestions(Data()).single;
      expect(suggestion.kind, SuggestionKind.duplicateImport);
      expect(suggestion.severity, SuggestionSeverity.warning);
      expect(suggestion.subject, 'Card');
      expect(suggestion.accounts, <Account>[card]);
      expect(suggestion.transactions, <Transaction>[copy]);
      expect(suggestion.amount, 20);

      deleteTransactions(suggestion.transactions, Data());
      expect(copy.isDeleted, isTrue);
      expect(original.isDeleted, isFalse);
      expect(findBookkeepingSuggestions(Data()), isEmpty);
    });

    test('skips reconciled imports, other amounts, imports far apart, transfers and imports without a bank id', () {
      final Account card = account('Card', AccountType.credit);
      charge(card, -20, DateTime(2024, 6, 1), 'R').fieldStatus.value = TransactionStatus.reconciled;
      charge(card, -20, DateTime(2024, 6, 2), 'R');
      charge(card, -20, DateTime(2024, 6, 1), 'M');
      charge(card, -21, DateTime(2024, 6, 2), 'M');
      charge(card, -20, DateTime(2024, 6, 1), 'F');
      charge(card, -20, DateTime(2024, 6, 1).add(const Duration(days: duplicateImportMaxDays + 1)), 'F');
      charge(card, -20, DateTime(2024, 6, 1), 'T');
      charge(card, -20, DateTime(2024, 6, 2), 'T', isTransfer: true);
      charge(card, -20, DateTime(2024, 6, 1), '');
      charge(card, -20, DateTime(2024, 6, 2), '');

      expect(findDuplicateImports(Data().getTransactions().toList()), isEmpty);
    });

    test('skips the ids the importers make up, which two imports of different files share', () {
      final Account card = account('Card', AccountType.credit);
      charge(card, -20, DateTime(2024, 6, 1), 'csv_row_3');
      charge(card, -20, DateTime(2024, 6, 2), 'csv_row_3');
      charge(card, -20, DateTime(2024, 6, 1), 'investment_csv_3');
      charge(card, -20, DateTime(2024, 6, 2), 'investment_csv_3');

      expect(findDuplicateImports(Data().getTransactions().toList()), isEmpty);
    });
  });

  group('card balance transfers', () {
    /// Adds a regular transaction of [amount] to [card] on [date].
    Transaction use(Account card, double amount, DateTime date) => add(card, null, amount, date);

    test('finds the balance a replaced card was left with, paid by the first payment of its successor', () {
      final Account old = account('Old card', AccountType.credit);
      final Account next = account('New card', AccountType.credit);
      use(old, -100, DateTime(2024, 1, 5));
      use(old, -50.5, DateTime(2024, 1, 20));
      use(next, -30, DateTime(2024, 2, 3));
      final Transaction payment = use(next, 180.5, DateTime(2024, 3, 1));

      final BookkeepingSuggestion suggestion = findCardBalanceTransfers(
        Data().getTransactions().toList(),
        Data(),
      ).single;
      expect(suggestion.kind, SuggestionKind.cardBalanceTransfer);
      expect(suggestion.severity, SuggestionSeverity.warning);
      expect(suggestion.subject, 'Old card → New card');
      expect(suggestion.transactions, <Transaction>[payment]);
      expect(suggestion.accounts, <Account>[old, next]);
      expect(suggestion.suggestedAccount, next);
      expect(suggestion.amount, 150.5);
      expect(suggestion.transfer, (date: DateTime(2024, 2, 3), amount: 150.5));

      final Transaction transfer = addTransfer(
        account: old,
        from: next,
        amount: suggestion.transfer!.amount,
        date: suggestion.transfer!.date,
        data: Data(),
      );
      expect(transfer.relatedAccount, next);
      Data().recalculateBalances();
      expect(old.balance, moreOrLessEquals(0));
      expect(next.balance, moreOrLessEquals(0));
      expect(findCardBalanceTransfers(Data().getTransactions().toList(), Data()), isEmpty);
    });

    test('skips payments that pay another amount, come too late, or are in another currency', () {
      final Account old = account('Old card', AccountType.credit);
      final Account other = account('Other card', AccountType.credit);
      final Account euro = account('Euro card', AccountType.credit)..fieldCurrency.value = 'EUR';
      use(old, -100, DateTime(2024, 1, 5));
      use(other, -30, DateTime(2024, 2, 3));
      use(other, 120, DateTime(2024, 3, 1));
      final Account late = account('Late card', AccountType.credit);
      use(late, -60, DateTime(2024, 1, 5).add(const Duration(days: cardReplacementDays - 10)));
      use(late, 160, DateTime(2024, 1, 5).add(const Duration(days: cardReplacementDays + 1)));
      use(euro, -30, DateTime(2024, 2, 3));
      use(euro, 130, DateTime(2024, 3, 1));

      expect(findCardBalanceTransfers(Data().getTransactions().toList(), Data()), isEmpty);
    });
  });
}
