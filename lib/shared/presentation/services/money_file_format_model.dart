import 'dart:typed_data';

import 'package:money/data/models/data_source_model.dart';
import 'package:money/shared/domain/data_facade.dart';

/// All the data written as a new file: its bytes, or the error that kept it from being written; exactly one is set.
typedef MoneyFileBytes = ({Uint8List? bytes, String? error});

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

  /// Writes the pending changes of [data] into the file at [filePath], keeping the previous file as a backup, and
  /// marks them saved; returns null on success, else the error message, with every change still pending.
  Future<String?> saveInPlace(Data data, String filePath);

  /// Returns all of [data] as the content of a new file of this format; changes stay pending.
  Future<MoneyFileBytes> toBytes(Data data);
}
