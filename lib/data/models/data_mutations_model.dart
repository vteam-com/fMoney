import 'package:flutter/foundation.dart';

/// How many objects are added, changed and deleted since the last save.
typedef MutationCounts = ({int added, int changed, int deleted});

/// Tracking changes of data
class DataMutations extends ChangeNotifier {
  /// Creates a mutable tracker for add/change/delete counters.
  DataMutations();

  int added = 0;
  int changed = 0;
  int deleted = 0;
  DateTime lastDateTimeChanged = DateTime.now();

  /// Increments mutation counters and updates the last edit time.
  void increaseNumber({
    int increaseAdded = 0,
    int increaseChanged = 0,
    int increaseDeleted = 0,
  }) {
    lastDateTimeChanged = DateTime.now();
    added += increaseAdded;
    changed += increaseChanged;
    deleted += increaseDeleted;
    notifyListeners();
  }

  /// Indicate of any data has changed Added or Deleted
  bool isMutated() {
    return numberOfChanges() > 0;
  }

  /// Returns the total number of mutations.
  int numberOfChanges() {
    return added + changed + deleted;
  }

  /// Resets all mutation counters and updates the last edit time.
  void reset() {
    lastDateTimeChanged = DateTime.now();
    added = 0;
    changed = 0;
    deleted = 0;
    notifyListeners();
  }

  /// Sets the counters to [counts], e.g. the pending changes counted in the data after a save, and notifies.
  void setCounts(MutationCounts counts) {
    added = counts.added;
    changed = counts.changed;
    deleted = counts.deleted;
    notifyListeners();
  }

  /// Updates [lastDateTimeChanged] to now.
  void setLastEditToNow() {
    lastDateTimeChanged = DateTime.now();
    notifyListeners();
  }
}
