import 'dart:typed_data';

import 'package:money/data/models/data_source_model.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/pending_changes_model.dart';

/// What writing the data produced: the pending [changes] it wrote, to mark saved once the file is in its place, and
/// the [bytes] of the new file (null when a file was updated in place); or the [error] that kept it from being written,
/// with every change still pending.
typedef MoneyFileWritten = ({PendingChanges? changes, Uint8List? bytes, String? error});

/// A format the whole money data is stored in, read and written in full, such as SQLite (.mmdb) or CSV-ZIP (.mmcsv).
///
/// Formats are looked up in [moneyFileFormats]; adding one there is all the open, save and Save As commands need.
abstract class MoneyFileFormat {
  /// Creates a format.
  const MoneyFileFormat();

  /// The lowercase file extension of this format, with its leading dot.
  String get extension;

  /// Loads the file of [source] into [data]; returns false when the file is missing or cannot be opened, and throws
  /// when it is damaged.
  Future<bool> load(Data data, DataSource source);

  /// Writes the pending changes of [data] into the file at [filePath], keeping the previous file as a backup;
  /// returns the changes written, which stay pending until the caller marks them saved, or the error.
  Future<MoneyFileWritten> saveInPlace(Data data, String filePath);

  /// Returns all of [data] as the bytes of a new file of this format, with the pending changes it holds, which stay
  /// pending until the caller marks them saved; or the error.
  Future<MoneyFileWritten> toBytes(Data data);
}
