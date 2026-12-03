/// Most transactions remembered, so the view that shows them stays quick to filter.
const int _maxFound = 500;

/// The transactions the last search or find tool found. The app keeps them between answers, so the model
/// can show them in the Transactions view without copying their ids, and the app can offer a button for them.
class AiFoundTransactions {
  /// Ids found by the last tool that found transactions.
  final List<int> _ids = <int>[];

  /// Count of the times transactions were found, to tell whether an answer found any.
  int _version = 0;

  /// Ids found by the last tool that found transactions, at most [_maxFound].
  List<int> get ids => List<int>.unmodifiable(_ids);

  /// Changes each time [remember] is called.
  int get version => _version;

  /// Remembers [ids] as the transactions last found, in place of the previous ones.
  void remember(Iterable<int> ids) {
    _ids
      ..clear()
      ..addAll(ids.take(_maxFound));
    _version++;
  }
}
