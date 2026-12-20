import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/sql_row_write_model.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';

/// The pending changes of one table as a save captured them: its [collection] and the [writes] of its changes.
typedef _CapturedTable = ({MoneyObjects<DataObject> collection, List<PendingWrite<DataObject>> writes});

/// The pending changes of every table, captured when a save starts writing them.
///
/// Once the file holds them, [markSaved] marks saved only what was written and is unchanged since, so an edit made
/// while the file was being written stays pending.
class PendingChanges {
  /// Captures the pending changes of [collections], in the order a save writes them.
  PendingChanges.capture(Iterable<MoneyObjects<DataObject>> collections)
    : _tables = <_CapturedTable>[
        for (final MoneyObjects<DataObject> collection in collections)
          (collection: collection, writes: collection.pendingWrites()),
      ];

  /// The captured changes, table by table.
  final List<_CapturedTable> _tables;

  /// Returns the rows that write the captured changes into a SQLite file, table by table.
  List<SqlTableWrites> get sqlWrites => <SqlTableWrites>[
    for (final _CapturedTable table in _tables)
      (
        tableName: table.collection.tableName,
        rows: <SqlRowWrite>[for (final PendingWrite<DataObject> pending in table.writes) pending.write],
      ),
  ];

  /// Marks the captured changes as matching the file just written (see [MoneyObjects.commitWritten]).
  void markSaved() {
    for (final _CapturedTable table in _tables) {
      table.collection.commitWritten(table.writes);
    }
  }
}
