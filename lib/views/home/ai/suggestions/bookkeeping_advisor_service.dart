import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/statement_gap_model.dart';
import 'package:money/shared/domain/statement_gaps_helper.dart';
import 'package:money/shared/domain/suggestion_group_model.dart';
import 'package:money/widgets/state/preferences_controller.dart';

/// Preference holding the keys of the suggestions the user dismissed.
final String _dismissedPreferenceKey = ViewId.viewAI.getViewPreferenceId('assistantDismissedSuggestions');

/// Keeps the bookkeeping suggestions for the open data, recomputed only after the data changes,
/// and remembers the ones the user dismissed. Notifies when a suggestion is dismissed.
class BookkeepingAdvisor extends ChangeNotifier {
  /// Creates the advisor of the suggestions for [_data].
  BookkeepingAdvisor._(this._data);

  /// The one advisor of the app, over the app's data.
  static final BookkeepingAdvisor instance = BookkeepingAdvisor._(Data());

  /// The data the suggestions are found in.
  final Data _data;

  List<BookkeepingSuggestion> _all = <BookkeepingSuggestion>[];
  List<StatementGap> _gaps = <StatementGap>[];
  final Set<String> _dismissed = <String>{};
  bool _isDismissedLoadStarted = false;
  DateTime? _stamp;
  int _stampCount = -1;

  /// Suggestions for the current data that the user has not dismissed, warnings first.
  List<BookkeepingSuggestion> get suggestions {
    _loadDismissed();
    _refresh();
    return _all.where((BookkeepingSuggestion s) => !_dismissed.contains(s.key)).toList();
  }

  /// Suggestions of [group] for the current data that the user has not dismissed, warnings first.
  List<BookkeepingSuggestion> suggestionsOf(SuggestionGroup group) =>
      suggestions.where((BookkeepingSuggestion s) => s.kind.group == group).toList();

  /// How many findings wait in [group]: its suggestions and, for [SuggestionGroup.statements], the statement gaps
  /// listed with them.
  int countOf(SuggestionGroup group) =>
      suggestionsOf(group).length + (group == SuggestionGroup.statements ? statementGaps.length : 0);

  /// Stretches of the accounts that no bank statement covers, account by account, oldest first.
  List<StatementGap> get statementGaps {
    _refresh();
    return _gaps;
  }

  /// Finds the suggestions and statement gaps again when the data changed since they were last found.
  void _refresh() {
    final DateTime stamp = DataAccess.trackMutations.lastDateTimeChanged;
    final int count = _data.transactions.length;
    if (stamp != _stamp || count != _stampCount) {
      _all = findBookkeepingSuggestions(_data);
      _gaps = findStatementGapsOf(_data, today: DateTime.now());
      _stamp = stamp;
      _stampCount = count;
    }
  }

  /// Hides [suggestion] until the transactions it covers change, and remembers that across sessions.
  Future<void> dismiss(BookkeepingSuggestion suggestion) async {
    _dismissed.add(suggestion.key);
    notifyListeners();
    await PreferenceController.to.setStringList(_dismissedPreferenceKey, _dismissed.toList());
  }

  /// Forgets the cached suggestions, statement gaps and the dismissed keys, so each test starts afresh.
  @visibleForTesting
  void reset() {
    _all = <BookkeepingSuggestion>[];
    _gaps = <StatementGap>[];
    _dismissed.clear();
    _isDismissedLoadStarted = false;
    _stamp = null;
    _stampCount = -1;
  }

  /// Loads the dismissed keys once, then notifies so the suggestions shown are filtered.
  void _loadDismissed() {
    if (_isDismissedLoadStarted) {
      return;
    }
    _isDismissedLoadStarted = true;
    unawaited(
      PreferenceController.to.getStringList(_dismissedPreferenceKey).then((List<String> keys) {
        if (keys.isNotEmpty) {
          _dismissed.addAll(keys);
          notifyListeners();
        }
      }),
    );
  }
}
