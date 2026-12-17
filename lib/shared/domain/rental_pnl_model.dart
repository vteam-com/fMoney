import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/rental_category_role_enum.dart';

const double _percentScale = 100;
const double _zero = 0;
const int _textPaddingWidth = 15;

/// Represents rental pn l.
class RentalPnL {
  RentalPnL({
    required this.date,
    this.currency = SharedStrings.currencyUsd,
  });

  final DateTime date;

  String currency;

  /// Ownership percentage of each owner, by owner name.
  Map<String, double> distributions = <String, double>{};

  /// Total of each category role; expenses are negative.
  final Map<RentalCategoryRole, double> _amounts = <RentalCategoryRole, double>{};

  @override
  String toString() {
    String text = textAmount('Income', income) + textAmount('Expenses', expenses);
    for (final RentalCategoryRole role in _expenseRoles) {
      text += textAmount('  ${role.name[0].toUpperCase()}${role.name.substring(1)}', amountOf(role));
    }
    text += textAmount('Profit', profit);

    text += appendDistribution();

    return text;
  }

  /// Appends distribution percentages to the profit text.
  String appendDistribution() {
    String text = '';

    // Named by their owner, never empty
    distributions.forEach((String name, double percentage) {
      text += textAmount(name, profit * (percentage / _percentScale));
    });
    return text;
  }

  /// Adds [amount] to the total of [role].
  void add(RentalCategoryRole role, double amount) {
    _amounts[role] = amountOf(role) + amount;
  }

  /// Returns the total of [role].
  double amountOf(RentalCategoryRole role) => _amounts[role] ?? _zero;

  /// Returns the sum of all expense categories.
  double get expenses => _expenseRoles.fold(_zero, (double sum, RentalCategoryRole role) => sum + amountOf(role));

  /// The roles whose amounts are expenses, in declaration order.
  static Iterable<RentalCategoryRole> get _expenseRoles =>
      RentalCategoryRole.values.where((RentalCategoryRole role) => role.isExpense);

  /// Total of the incomes.
  double get income => amountOf(RentalCategoryRole.income);

  /// Returns total profit (income + expenses, where expenses are negative).
  double get profit => income + expenses; // since Expense is stored as a negative value we use a [+]

  /// Formats a labeled amount string with padding for column alignment.
  String textAmount(String text, double amount) {
    final String textPadded = '$text:'.padRight(_textPaddingWidth);
    final String amountPadded = getAmountAsStringUsingCurrency(
      amount,
      iso4217code: currency,
    ).padLeft(_textPaddingWidth);
    return '$textPadded${SharedStrings.tab}$amountPadded${SharedStrings.lineFeed}';
  }
}
