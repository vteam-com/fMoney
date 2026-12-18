// ignore_for_file: unnecessary_this

import 'dart:math';
import 'dart:ui' show Color;

import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/stock_summary_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/card_statement_model.dart';
import 'package:money/shared/domain/card_statement_outcome_model.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/investments_collection.dart';
import 'package:money/shared/domain/loan_payment_entity.dart';
import 'package:money/shared/domain/loan_payments_collection.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/securities_collection.dart';
import 'package:money/shared/domain/transaction_operations_interface.dart';
import 'package:money/shared/domain/transactions_collection.dart';

/// Statement segment gradient start color (accrual start).
const Color _segmentGradientStart = Color.fromARGB(255, 249, 175, 4); // red

/// Statement segment gradient end color (statement-close row of a paid statement).
const Color _segmentGradientEnd = Color(0xFF43A047); // green

/// Statement segment gradient end color of a statement whose payment does not match its balance.
const Color _segmentMismatchEnd = Color(0xFFF4511E); // orange red

/// Frame color of the charges left unpaid.
const Color _segmentUnpaid = Color(0xFFD32F2F); // red

const int _zeroInt = 0;
const int _oneInt = 1;
const double _zeroDouble = 0.0;
const double _negativeMultiplier = -1.0;
const int _intBitCount = 32;

/// How far back from a card payment its statement balance is looked for: a statement is paid within this many days.
const int creditCardLookbackDays = 60;

/// Represents accounts.
class Accounts extends MoneyObjects<Account> with NamedMoneyObjects<Account> {
  /// Creates the collection of the Accounts table.
  Accounts() : super(tableName: SharedStrings.tableAccounts, displayNameKey: AppTranslationKeys.accounts);

  /// Returns whether account lists include closed accounts; bound to the user preference by the presentation layer.
  bool Function() isIncludingClosedAccounts = () => false;

  @override
  Account instanceFromJson(MyJson json) {
    return Account.fromJson(json);
  }

  @override
  void onAllDataLoaded() {
    for (final Account account in iterableList()) {
      account.fieldCount.value = _zeroInt;
      account.balance = account.fieldOpeningBalance.value.asDouble();
      account.minBalancePerYears.clear();
      account.maxBalancePerYears.clear();

      // TODO when we deal with downloading online
      // account.onlineAccountInstance = Data().onlineAccounts.get(this.onlineAccountId);

      // TODO as seen in MyMoney.net
      // if (!string.IsNullOrEmpty(this.categoryForPrincipalName))
      // {
      //   this.CategoryForPrincipal = myMoney.Categories.GetOrCreateCategory(this.categoryForPrincipalName, CategoryType.Expense);
      //   this.categoryForPrincipalName = null;
      // }
      // if (!string.IsNullOrEmpty(this.categoryForInterestName))
      // {
      //   this.categoryForInterest = myMoney.Categories.GetOrCreateCategory(this.categoryForInterestName, CategoryType.Expense);
      //   this.categoryForInterestName = null;
      // }
    }

    // Cumulate
    final List<Transaction> transactionsSortedByDate = this.data
        .getTransactions()
        .sorted(Transaction.compareOldestFirst)
        .toList();

    for (final Transaction t in transactionsSortedByDate) {
      final Account? account = get(t.fieldAccountId.value);
      if (account != null) {
        if (account.isInvestmentAccount()) {
          t.getOrCreateInvestment();
        }

        account.fieldCount.value++;
        account.balance += t.fieldAmount.value.asDouble();

        final int yearOfTheTransaction = t.fieldDateTime.value!.year;

        // Min Balance of the year
        final double currentMinBalanceValue =
            account.minBalancePerYears[yearOfTheTransaction] ?? IntValues.maxSigned(_intBitCount).toDouble();
        account.minBalancePerYears[yearOfTheTransaction] = min(
          currentMinBalanceValue,
          account.balance,
        );

        // Max Balance of the year
        final double currentMaxBalanceValue =
            account.maxBalancePerYears[yearOfTheTransaction] ?? IntValues.minSigned(_intBitCount).toDouble();
        account.maxBalancePerYears[yearOfTheTransaction] = max(
          currentMaxBalanceValue,
          account.balance,
        );

        // keep track of the most recent record transaction for the account
        if (t.fieldDateTime.value != null) {
          if (account.fieldUpdatedOn.value == null ||
              account.fieldUpdatedOn.value!.compareTo(t.fieldDateTime.value!) < _zeroInt) {
            account.fieldUpdatedOn.value = t.fieldDateTime.value;
          }
        }
      }
    }

    // Increase the balance of any investment account with the current Stock value
    for (final Account account in iterableList().where((Account account) => account.isInvestmentAccount())) {
      final double holdingsValue = holdingsOf(account).fold(
        _zeroDouble,
        (double sum, StockSummary holding) => sum + holding.holdingValue,
      );
      account.fieldStockHoldingEstimation.value.setAmount(holdingsValue);
      account.balance += holdingsValue;
    }

    // Loans
    final List<Account> accountLoans = this
        .iterableList()
        .where(
          (Account account) => account.fieldType.value == AccountType.loan,
        )
        .toList();
    for (final Account account in accountLoans) {
      final LoanPayment? latestPayment = getAccountLoanPayments(account, this.data).lastOrNull;
      if (latestPayment != null) {
        account.fieldUpdatedOn.value = latestPayment.fieldDate.value;
        account.balance = latestPayment.fieldBalance.value.asDouble() * _negativeMultiplier;
      }
    }

    // Credit Card "Paid On" date
    // attempt to match Statement balance to a payment
    for (final Account account in iterableList().where(
      (Account a) => a.fieldType.value == AccountType.credit,
    )) {
      _updateCreditCardPaidOn(account);
    }
  }

  /// Returns active accounts filtered by [types] and optional [isActive] status.
  List<Account> activeAccounts(
    List<AccountType> types, {
    bool? isActive = true,
  }) {
    return iterableList().where((Account item) {
      if (!item.matchType(types)) {
        return false;
      }
      if (isActive == null) {
        return true;
      }
      return item.isOpen == isActive;
    }).toList();
  }

  /// Creates and adds a new account with a unique name derived from [accountName].
  Account addNewAccount(String accountName) {
    // add a new Account
    final Account account = Account();
    account.fieldName.value = uniqueName(accountName);
    account.isOpen = true;

    this.appendNewMoneyObject(account, fireNotification: false);
    return account;
  }

  /// Walks [transactions] back in time from [indexStartingFrom] down to [validDateInThePast], looking for a
  /// running balance equal to [amountToMatch].
  ///
  /// Returns the first transaction met whose balance matches as [match]; when none does, [closest] is the one whose
  /// balance comes nearest, a diagnostic hint revealing missing or extra transactions. Both are null for an empty
  /// window.
  static ({Transaction? match, Transaction? closest}) _findBalanceInWindow(
    List<Transaction> transactions,
    int indexStartingFrom,
    DateTime validDateInThePast,
    double amountToMatch,
  ) {
    Transaction? closest;
    double smallestDelta = double.infinity;
    for (int i = indexStartingFrom; i >= _zeroInt; i--) {
      final Transaction t = transactions[i];
      if (t.fieldDateTime.value!.isBefore(validDateInThePast)) {
        break;
      }
      final double delta = t.balance - amountToMatch;
      if (isConsideredZero(delta)) {
        return (match: t, closest: null);
      }
      if (delta.abs() < smallestDelta) {
        smallestDelta = delta.abs();
        closest = t;
      }
    }
    return (match: null, closest: closest);
  }

  /// Finds an account by ID and optional account type.
  Account? findByIdAndType(
    String accountId,
    AccountType? accountType,
  ) {
    return iterableList().firstWhereOrNull((Account account) {
      return account.fieldAccountId.value == accountId &&
          (accountType == null || account.fieldType.value == accountType);
    });
  }

  /// Returns sorted account names for display.
  List<String> getSortedAccountNames() {
    return getListSorted().map((Account a) => a.fieldName.value).toList();
  }

  /// Returns the holdings of [account], one per security symbol with shares: the shares adjusted
  /// for splits, the current share price (0 when no security has the symbol) and the average cost.
  List<StockSummary> holdingsOf(Account account) {
    final Map<String, List<Investment>> investmentsBySymbol = groupBy(
      this.data.getInvestments().where(
        (Investment investment) =>
            investment.transactionInstance?.fieldAccountId.value == account.uniqueId &&
            this.data.getSecurity(investment.fieldSecurity.value) != null,
      ),
      (Investment investment) => this.data.getSecurity(investment.fieldSecurity.value)!.fieldSymbol.value,
    );

    final List<StockSummary> holdings = <StockSummary>[];
    investmentsBySymbol.forEach((String symbol, List<Investment> investments) {
      final double shares = Investments.applyHoldingSharesAdjustedForSplits(investments.toList());
      if (!isConsideredZero(shares)) {
        final double cost = investments.fold(
          _zeroDouble,
          (double sum, Investment investment) => sum + investment.costForShares,
        );
        final Security? security = this.data.getSecurityBySymbol(symbol);
        holdings.add(
          StockSummary(
            symbol: symbol,
            shares: shares,
            sharePrice: security?.fieldPrice.value.asDouble() ?? _zeroDouble,
            averageCost: cost / shares,
          ),
        );
      }
    });
    return holdings;
  }

  /// Lists only the accounts matching the user's choice about closed accounts, and no category funds.
  @override
  bool isListed(Account item) =>
      _isMatchingUserChoiceIncludingClosedAccount(item) && item.fieldType.value != AccountType.categoryFund;

  @override
  String nameOf(Account item) => item.fieldName.value;

  /// Shows an account id that no account has as the id itself.
  @override
  String nameOfMissingId(int id) => id.toString();

  /// Returns all open accounts.
  List<Account> getOpenAccounts() {
    return iterableList().where((Account account) => account.isOpen).toList();
  }

  /// Returns open, non-fake (real) accounts only.
  List<Account> getOpenRealAccounts() {
    return iterableList()
        .where(
          (Account account) => !account.isFakeAccount() && account.isOpen,
        )
        .toList();
  }

  /// Computes the sum of balances for accounts matching user choice.
  double getSumOfAccountBalances() {
    double sum = _zeroDouble;

    for (final Account account in iterableList()) {
      if (_isMatchingUserChoiceIncludingClosedAccount(account)) {
        sum += account.toNormalized(account.balance);
      }
    }
    return sum;
  }

  /// Returns all transactions associated with the given [account].
  Iterable<Transaction> getTransactions(Account account) => transactionsOf(account, this.data);

  /// Returns the live transactions of [account] in [data].
  static Iterable<Transaction> transactionsOf(Account account, TransactionOperations<Transaction> data) {
    return data.getTransactions().where(
      (Transaction t) => t.fieldAccountId.value == account.uniqueId,
    );
  }

  /// The statements of the credit cards, by the id of the transaction that shows each: its statement-close row (the
  /// last of an unpaid one), its first charge when unpaid, and its payment. Found with the balances.
  final Map<int, CardStatement> _cardStatements = <int, CardStatement>{};

  /// Returns the credit card statement [transaction] closes, starts unpaid or pays, or null.
  CardStatement? cardStatementOf(Transaction transaction) => _cardStatements[transaction.uniqueId];

  /// Splits the transactions of the credit card [account] into statements, each ending at the statement-close row a
  /// payment matches: sets their Paid On markers, frames them in the info panel, paid ones green, mismatched ones
  /// orange and the charges left unpaid red, and sets [Account.firstUnbalancedTransactionId].
  void _updateCreditCardPaidOn(Account account) {
    final List<Transaction> rows = getTransactions(account).toList();
    Transactions.applyRunningBalance(rows);
    for (final Transaction t in rows) {
      t.fieldPaidOn.value = '';
      t.pairHighlightColor = null;
      t.pairHighlightTopCap = false;
      t.pairHighlightBottomCap = false;
      _cardStatements.remove(t.uniqueId);
    }

    // Walk the payments back, matching each to the statement-close row whose balance it pays, else to the closest.
    final Map<int, ({Transaction payment, bool isPaid})> closes = <int, ({Transaction payment, bool isPaid})>{};
    for (int i = rows.length - _oneInt; i >= _zeroInt; i--) {
      final Transaction t = rows[i];
      if (!_isCardPayment(t)) {
        continue;
      }
      final ({Transaction? match, Transaction? closest}) found = _findBalanceInWindow(
        rows,
        i - _oneInt,
        t.fieldDateTime.value!.subtract(const Duration(days: creditCardLookbackDays)),
        t.fieldAmount.value.asDouble() * _negativeMultiplier,
      );
      final Transaction? close = found.match ?? found.closest;
      if (close != null) {
        // A row two payments point to keeps the earlier payment, the one walked last
        closes[rows.indexOf(close)] = (payment: t, isPaid: found.match != null);
      }
    }

    int start = _zeroInt;
    for (final int closeIndex in closes.keys.toList()..sort()) {
      final ({Transaction payment, bool isPaid}) close = closes[closeIndex]!;
      final CardStatement statement = _statementOf(
        rows,
        start,
        closeIndex,
        close.isPaid ? CardStatementOutcome.paid : CardStatementOutcome.mismatched,
        payment: close.payment,
      );
      final Transaction last = rows[closeIndex];
      last.fieldPaidOn.value = close.isPaid
          ? close.payment.dateTimeAsString
          : '⚠ ${close.payment.dateTimeAsString} ${_signedAmount(statement.difference, account)}';
      close.payment.fieldPaidOn.value = '↑ ${last.dateTimeAsString}';
      _cardStatements[last.uniqueId] = statement;
      _cardStatements[close.payment.uniqueId] = statement;
      _frame(rows, start, closeIndex, close.isPaid ? _segmentGradientEnd : _segmentMismatchEnd);
      start = closeIndex + _oneInt;
    }

    final int? unpaidCharge = _firstUnpaidChargeIndex(rows, start);
    if (unpaidCharge != null) {
      final CardStatement statement = _statementOf(
        rows,
        start,
        rows.length - _oneInt,
        CardStatementOutcome.unpaid,
      );
      rows[unpaidCharge].fieldPaidOn.value = '✗ ${_signedAmount(statement.balance, account)}';
      _cardStatements[rows[unpaidCharge].uniqueId] = statement;
      _frame(rows, start, rows.length - _oneInt, _segmentUnpaid, from: _segmentUnpaid);
    }

    // Only the statements after the last one paid in full are still off: a difference before it was made up since
    final List<int> closeIndexes = closes.keys.toList()..sort();
    final int lastPaid = closeIndexes.lastWhere((int index) => closes[index]!.isPaid, orElse: () => -_oneInt);
    final int? firstMismatch = closeIndexes.firstWhereOrNull((int index) => index > lastPaid);
    final int? firstUnbalanced = firstMismatch ?? unpaidCharge;
    account.firstUnbalancedTransactionId = firstUnbalanced == null ? -_oneInt : rows[firstUnbalanced].uniqueId;
  }

  /// Whether [t] is a payment of its card: money transferred in from another account.
  static bool _isCardPayment(Transaction t) => t.fieldAmount.value.asDouble() > _zeroDouble && t.isTransfer;

  /// Returns [amount] with its sign, in the currency of [account].
  static String _signedAmount(double amount, Account account) =>
      (amount >= _zeroDouble ? '+' : '-') +
      getAmountAsStringUsingCurrency(amount.abs(), iso4217code: account.getAccountCurrencyAsText());

  /// Returns the statement of [rows] from [first] to [last] (indexes), ending as [outcome], paid by [payment].
  static CardStatement _statementOf(
    List<Transaction> rows,
    int first,
    int last,
    CardStatementOutcome outcome, {
    Transaction? payment,
  }) {
    double charges = _zeroDouble;
    for (int i = first; i <= last; i++) {
      if (!_isCardPayment(rows[i])) {
        charges += rows[i].fieldAmount.value.asDouble();
      }
    }
    return CardStatement(
      first: rows[first],
      last: rows[last],
      charges: charges,
      balance: rows[last].balance,
      outcome: outcome,
      payment: payment,
    );
  }

  /// Frames [rows] from [first] to [last] (indexes) in the info panel, shading from [from] to [to].
  static void _frame(List<Transaction> rows, int first, int last, Color to, {Color from = _segmentGradientStart}) {
    final int length = last - first;
    for (int j = first; j <= last; j++) {
      final double ratio = length == _zeroInt ? _oneInt.toDouble() : (j - first) / length;
      rows[j].pairHighlightColor = Color.lerp(from, to, ratio) ?? to;
    }
    rows[first].pairHighlightTopCap = true;
    rows[last].pairHighlightBottomCap = true;
  }

  /// Returns the index in [rows] (oldest first, with running balances) of the first charge from [unpaidStart], the
  /// row after the last statement, when the card still owes money and that charge is older than a statement cycle;
  /// else null.
  static int? _firstUnpaidChargeIndex(List<Transaction> rows, int unpaidStart) {
    if (rows.isEmpty || isConsideredZero(rows.last.balance)) {
      return null;
    }
    final DateTime cycleAgo = DateTime.now().subtract(const Duration(days: creditCardLookbackDays));
    for (int i = unpaidStart; i < rows.length; i++) {
      if (!_isCardPayment(rows[i])) {
        return rows[i].fieldDateTime.value!.isBefore(cycleAgo) ? i : null;
      }
    }
    return null;
  }

  /// True if [account] is open, or closed accounts are included by the user's choice.
  bool _isMatchingUserChoiceIncludingClosedAccount(Account account) {
    return isIncludingClosedAccounts() || account.isOpen;
  }
}
