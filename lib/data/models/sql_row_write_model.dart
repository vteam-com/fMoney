import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/database_interface.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/json_helper.dart';

/// One row a save writes into a table of a SQLite file: an insert, an update or a delete.
///
/// Holds plain values only, so a save can hand its rows to a background isolate and keep the screen responsive.
class SqlRowWrite {
  /// Inserts [row] as a new row.
  const SqlRowWrite.insert(this.row) : kind = MutationType.inserted, where = '';

  /// Replaces the columns of the row matching [where] with [row].
  const SqlRowWrite.update(this.row, this.where) : kind = MutationType.changed;

  /// Deletes the row matching [where].
  const SqlRowWrite.delete(this.where) : kind = MutationType.deleted, row = const <String, dynamic>{};

  /// Returns the row a save writes for the pending change of [item]: an insert, an update or a delete;
  /// null when [item] has no pending change.
  static SqlRowWrite? pendingOf(DataObject item) => switch (item.mutation) {
    MutationType.inserted => SqlRowWrite.insert(item.getPersistableJSon()),
    MutationType.changed => SqlRowWrite.update(item.getPersistableJSon(), item.getWhereClause()),
    MutationType.deleted => SqlRowWrite.delete(item.getWhereClause()),
    _ => null,
  };

  /// What is done to the row: [MutationType.inserted], [MutationType.changed] or [MutationType.deleted].
  final MutationType kind;

  /// The column values written; empty for a delete.
  final MyJson row;

  /// The SQL condition picking the row updated or deleted; empty for an insert.
  final String where;

  /// Writes this row into [tableName] of [db].
  void applyTo(DatabaseInterface db, String tableName) {
    switch (kind) {
      case MutationType.inserted:
        db.itemInsert(tableName, row);
      case MutationType.deleted:
        db.itemDelete(tableName, where);
      default:
        db.itemUpdate(tableName, row, where);
    }
  }
}

/// A pending change a save captured: the [object] changed and the [write] that stores its change.
typedef PendingWrite<T extends DataObject> = ({T object, SqlRowWrite write});

/// The rows a save writes into the table [tableName].
typedef SqlTableWrites = ({String tableName, List<SqlRowWrite> rows});
