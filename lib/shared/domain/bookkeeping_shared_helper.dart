import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// Separator of the parts of a suggestion's key.
const String suggestionKeySeparator = ':';

/// Arrow between the account paying and the account paid in a transfer suggestion's subject.
const String suggestionTransferArrow = ' → ';

/// Separator of the accounts listed in a suggestion's subject.
const String suggestionAccountsSeparator = ', ';

const String _whitespace = r'\s+';
const String _singleSpace = ' ';

const int _hashSeed = 17;
const int _hashMultiplier = 31;
const int _hashMask = 0x7fffffff;
const double _zero = 0.0;

/// Days a payment takes to reach the card it pays; one of the same amount on the card by then is the same payment.
const int paymentSettleDays = 10;

/// Returns the payee name and the memo of [t] that tell what it is, in lower case with single spaces, payee first;
/// a transfer's payee is cleared, so its memo is what still names it.
List<String> bookkeepingTextsOf(Transaction t) => <String>{
  for (final String text in <String>[t.payeeName, t.fieldMemo.value])
    if (text.trim().isNotEmpty) text.trim().toLowerCase().replaceAll(RegExp(_whitespace), _singleSpace),
}.toList();

/// Returns a key that stays the same as long as the rule [kind] finds the same [transactions].
String suggestionKeyOf(SuggestionKind kind, List<Transaction> transactions) =>
    suggestionKeyOfIds(kind, transactions.map((Transaction t) => t.uniqueId));

/// Returns a key that stays the same as long as the rule [kind] finds the same [ids], in any order.
String suggestionKeyOfIds(SuggestionKind kind, Iterable<int> ids) {
  final List<int> sortedIds = ids.toList()..sort();
  final int hash = sortedIds.fold(_hashSeed, (int h, int id) => (h * _hashMultiplier + id) & _hashMask);
  return '${kind.name}$suggestionKeySeparator${sortedIds.length}$suggestionKeySeparator$hash';
}

/// Returns [transactions] oldest first.
List<Transaction> sortOldestFirst(List<Transaction> transactions) => transactions..sort(Transaction.compareOldestFirst);

/// Sums the absolute amounts of [transactions].
double sumOfAbsoluteAmounts(List<Transaction> transactions) =>
    transactions.fold(_zero, (double total, Transaction t) => total + t.amount.abs());
