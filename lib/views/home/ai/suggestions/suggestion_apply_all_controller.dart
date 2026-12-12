import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Longest wait between two rows starting their animation when a fix is applied to all of them.
const Duration _maxStagger = Duration(milliseconds: 60);

/// Longest wait, over all rows, before the last row starts its animation.
const Duration _maxTotalStagger = Duration(milliseconds: 600);

/// How to play a row's fix animation after a delay, and how to bring the row back.
typedef _RowAnimation = ({Future<void> Function(Duration delay) play, VoidCallback reset});

/// Plays the fix animation of every row of one suggestion card, one after the other, so a fix applied to all of
/// them shows each row being fixed. Rows attach themselves while they are shown; [isRunning] tells them and the card
/// to hold their buttons meanwhile, and [isBusy] tells the card to hold its own while one row is being fixed too.
class SuggestionApplyAllController extends ChangeNotifier {
  /// The shown rows, in the order they attached: how to play and how to reset each one.
  final Map<Object, _RowAnimation> _rows = <Object, _RowAnimation>{};

  /// The rows being fixed on their own, from their animation until their edit is made.
  final Set<Object> _fixingRows = <Object>{};

  /// Whether this controller was disposed, with the card, while a fix ran.
  bool _isDisposed = false;

  /// Whether a fix is being applied to all the rows.
  bool _isRunning = false;

  /// Whether a fix is being applied to all the rows or to any one of them.
  bool get isBusy => _isRunning || _fixingRows.isNotEmpty;

  /// Whether a fix is being applied to all the rows.
  bool get isRunning => _isRunning;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  /// Registers the row [owner]: [play] runs its animation after a delay, [reset] brings it back.
  void attach(Object owner, {required Future<void> Function(Duration delay) play, required VoidCallback reset}) {
    _rows[owner] = (play: play, reset: reset);
  }

  /// Forgets the row [owner], once it is no longer shown.
  void detach(Object owner) => _rows.remove(owner);

  /// Runs [fix], the animation and edit of the row [owner] fixed on its own, keeping [isBusy] meanwhile.
  Future<void> runRowFix(Object owner, Future<void> Function() fix) async {
    _setRowFixing(owner, isFixing: true);
    try {
      await fix();
    } finally {
      _setRowFixing(owner, isFixing: false);
    }
  }

  /// Plays the animation of every row, each a little after the one before, and completes when all have played;
  /// then [edit] makes the change, and the rows still shown (those it could not fix) come back.
  Future<void> run(VoidCallback edit) async {
    _isRunning = true;
    notifyListeners();
    try {
      final List<_RowAnimation> rows = _rows.values.toList();
      final Duration stagger = Duration(
        microseconds: min(_maxStagger.inMicroseconds, _maxTotalStagger.inMicroseconds ~/ max(1, rows.length)),
      );
      await Future.wait(<Future<void>>[
        for (int i = 0; i < rows.length; i++) rows[i].play(stagger * i),
      ]);
      edit();
      // The fixed rows go with the next frame; only those left come back
      await SchedulerBinding.instance.endOfFrame;
    } finally {
      // Also when the edit failed, so the rows and buttons come back
      if (!_isDisposed) {
        for (final _RowAnimation row in _rows.values) {
          row.reset();
        }
        _isRunning = false;
        notifyListeners();
      }
    }
  }

  /// Marks the row [owner] as being fixed on its own, or no longer, telling listeners when [isBusy] may change.
  void _setRowFixing(Object owner, {required bool isFixing}) {
    final bool changed = isFixing ? _fixingRows.add(owner) : _fixingRows.remove(owner);
    if (changed && !_isDisposed) {
      notifyListeners();
    }
  }
}
