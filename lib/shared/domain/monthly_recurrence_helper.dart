/// Share of the months that have transactions a payee must be paid in to count as a monthly payment.
const double monthlyRecurrenceMinShareOfMonths = 0.75;

/// Fewest distinct months a payee must be paid in to count as a monthly payment.
const int monthlyRecurrenceMinMonths = 3;

/// Months per year, used to give each calendar month a unique index.
const int _monthsPerYear = 12;

/// Returns a unique index for the calendar month of [date].
int _monthIndex(DateTime date) => date.year * _monthsPerYear + date.month;

/// Returns how many distinct calendar months [dates] fall in.
int countDistinctMonths(Iterable<DateTime> dates) => dates.map(_monthIndex).toSet().length;

/// Returns true when a payee paid on [dates] is a monthly payment.
///
/// [monthsWithTransactions] is how many distinct months of the searched range have any transaction,
/// so a partial year or a gap in the data does not count against the payee.
/// Several payments in the same month count as one month.
bool isMonthlyRecurrence({
  required Iterable<DateTime> dates,
  required int monthsWithTransactions,
}) {
  final int paidMonths = countDistinctMonths(dates);
  final int requiredMonths = (monthsWithTransactions * monthlyRecurrenceMinShareOfMonths).ceil();
  return paidMonths >= monthlyRecurrenceMinMonths && paidMonths >= requiredMonths;
}
