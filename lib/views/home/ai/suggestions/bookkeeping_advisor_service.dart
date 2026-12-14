import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/data_facade.dart';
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
  final Set<String> _dismissed = <String>{};
  bool _isDismissedLoadStarted = false;
  DateTime? _stamp;
  int _stampCount = -1;

  /// Suggestions for the current data that the user has not dismissed, warnings first.
  List<BookkeepingSuggestion> get suggestions {
    _loadDismissed();
    final DateTime stamp = DataAccess.trackMutations.lastDateTimeChanged;
    final int count = _data.transactions.length;
    if (stamp != _stamp || count != _stampCount) {
      _all = findBookkeepingSuggestions(_data);
      _stamp = stamp;
      _stampCount = count;
    }
    return _all.where((BookkeepingSuggestion s) => !_dismissed.contains(s.key)).toList();
  }

  /// Hides [suggestion] until the transactions it covers change, and remembers that across sessions.
  Future<void> dismiss(BookkeepingSuggestion suggestion) async {
    _dismissed.add(suggestion.key);
    notifyListeners();
    await PreferenceController.to.setStringList(_dismissedPreferenceKey, _dismissed.toList());
  }

  /// Forgets the cached suggestions and the dismissed keys, so each test starts afresh.
  @visibleForTesting
  void reset() {
    _all = <BookkeepingSuggestion>[];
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
