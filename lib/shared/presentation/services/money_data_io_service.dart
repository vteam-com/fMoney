// Imports
import 'dart:async';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/database_interface.dart';
import 'package:money/data/storages/database_storage.dart';
import 'package:money/helpers/file_systems_service.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/screen_paint_helper.dart'
    if (dart.library.html) 'package:money/helpers/screen_paint_web_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/presentation/services/money_file_format_model.dart';

/// Reads and writes all the money data as a SQLite database or a CSV-ZIP archive; see [MoneyFileFormat] for
/// picking one by file.
class MoneyDataIO {
  /// Creates the reader and writer; [openDatabase] makes the database the SQLite files are read and written with.
  MoneyDataIO({DatabaseInterface Function()? openDatabase}) : _openDatabase = openDatabase ?? MyDatabase.new;

  /// Makes the database a SQLite file is read or written with.
  final DatabaseInterface Function() _openDatabase;

  /// Suffix of the copy kept of a file before it is overwritten.
  static const String _backupFileSuffix = '.bak';

  /// Suffix of the file a CSV-ZIP save writes before moving it over the real file.
  static const String _temporaryFileSuffix = '.tmp';

  /// Loads data from SQLite database file.
  Future<bool> loadFromSql(
    Data data, {
    required String filePath,
    required Uint8List fileBytes,
  }) async {
    // Load from SQLite
    final String? pathToDatabaseFile = await validateDataBasePathIsValidAndExist(filePath, fileBytes);

    if (pathToDatabaseFile != null || fileBytes.isNotEmpty) {
      // Open or create the database
      final DatabaseInterface db = _openDatabase();

      try {
        await db.load(filePath, fileBytes);
        // Tables in dependency order (splits after transactions); a table missing from an older file loads empty
        for (final _Table table in _tables(data)) {
          // a spinner keeps turning on the web, where each table is read synchronously
          await letTheScreenPaintWhenDue();
          if (await db.tableExists(table.tableName)) {
            table.collection.loadFromJson(await _selectAll(db, table.tableName));
          }
        }
      } finally {
        // Close the database when done
        db.dispose();
      }
      return true;
    }
    return false;
  }

  /// Validates database file path and returns valid path or null.
  Future<String?> validateDataBasePathIsValidAndExist(
    String? filePath,
    Uint8List fileBytes,
  ) async {
    if (filePath == null || fileBytes.isNotEmpty) {
      return filePath;
    }
    // The web has no file system: there, a file opens only from its bytes
    return !kIsWeb && File(filePath).existsSync() ? filePath : null;
  }

  /// Saves the pending changes into the SQLite file at [filePath] with completion callback.
  ///
  /// The previous file is kept as `<file>.bak`, and all changes are written in one transaction:
  /// on any error nothing is written and every pending change stays pending.
  Future<bool> saveToSql(
    Data data, {
    required String filePath,
    required void Function(
      bool _, // success
      String _, //errorMessage
    )
    onSaveCompleted,
  }) async {
    return _saveInTransaction(
      data,
      filePath: filePath,
      onSaveCompleted: onSaveCompleted,
      writeTable: (DatabaseInterface db, String tableName, MoneyObjects<DataObject> collection) =>
          collection.saveSql(db, tableName),
    );
  }

  /// Writes every live object into a brand-new SQLite file at [filePath] and returns its bytes (used by Save As).
  ///
  /// On the web the database is made in the page instead, and [filePath] is not used.
  /// Pending changes stay pending: call [markAllSaved] once the file reached its destination.
  Future<MoneyFileBytes> writeAllToNewSqlFile(Data data, {required String filePath}) async {
    if (!kIsWeb) {
      final File file = File(filePath);
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
    String? errorMessage;
    Uint8List? bytes;
    await _saveInTransaction(
      data,
      filePath: filePath,
      commitState: false,
      onSaveCompleted: (bool success, String message) => errorMessage = success ? null : message,
      writeTable: (DatabaseInterface db, String tableName, MoneyObjects<DataObject> collection) =>
          collection.saveAllSql(db, tableName),
      onCommitted: (DatabaseInterface db) => bytes = db.toBytes(),
    );
    return (bytes: bytes, error: errorMessage);
  }

  /// Marks every collection as matching the saved file (see [MoneyObjects.onSaveCommitted]).
  void markAllSaved(Data data) {
    for (final _Table table in _tables(data)) {
      table.collection.onSaveCommitted();
    }
  }

  /// Runs [writeTable] for every table inside one SQL transaction, then [onCommitted] with the database still open,
  /// then (if [commitState]) marks the data as saved.
  Future<bool> _saveInTransaction(
    Data data, {
    required String filePath,
    required void Function(bool success, String errorMessage) onSaveCompleted,
    required void Function(DatabaseInterface db, String tableName, MoneyObjects<DataObject> collection) writeTable,
    bool commitState = true,
    void Function(DatabaseInterface db)? onCommitted,
  }) async {
    // the web has no file system: its database is always a new one in the page
    final bool isExistingFile = !kIsWeb && File(filePath).existsSync();
    final DatabaseInterface db = _openDatabase();
    try {
      await db.load(filePath, Uint8List(0));
      if (isExistingFile) {
        _keepBackupOf(filePath);
      }
      db.execute(SharedSqlStrings.sqlBeginTransaction);
      try {
        if (!await db.tableExists(SharedStrings.tableEvents)) {
          // Create the Events table if it doesn't exist
          db.execute(SharedSqlStrings.sqlCreateEventsTable);
        }
        for (final _Table table in _tables(data)) {
          writeTable(db, table.tableName, table.collection);
        }
        db.execute(SharedSqlStrings.sqlCommitTransaction);
      } catch (_) {
        db.execute(SharedSqlStrings.sqlRollbackTransaction);
        rethrow;
      }
      onCommitted?.call(db);
    } catch (e) {
      onSaveCompleted(false, e.toString());
      return false;
    } finally {
      db.dispose();
    }

    if (commitState) {
      markAllSaved(data);
    }
    onSaveCompleted(true, '');
    return true;
  }

  /// Copies [filePath] to `<file>.bak` (replacing an older backup) before it gets overwritten.
  void _keepBackupOf(String filePath) {
    final File file = File(filePath);
    if (file.existsSync()) {
      file.copySync('$filePath$_backupFileSuffix');
    }
  }

  // --- CSV Extension Methods ---

  /// Loads data from zipped CSV archive file.
  ///
  /// Every entry's checksum is verified: a damaged archive fails to load instead of
  /// opening with an empty table (the zip decoder otherwise returns no content for it).
  Future<void> loadFromZippedCsv(
    Data data,
    String filePathToLoad,
    Uint8List fileBytes,
  ) async {
    final List<int> bytes = fileBytes.isNotEmpty ? fileBytes : await File(filePathToLoad).readAsBytes();
    await loadFromArchive(data, ZipDecoder().decodeBytes(bytes, verify: true));
  }

  /// Loads data from archive containing multiple CSV files.
  ///
  /// Files are loaded in [_tables] order (not archive order) so that splits
  /// are attached to transactions that are already loaded.
  /// Lets the screen paint between files (see [letTheScreenPaintWhenDue]).
  Future<void> loadFromArchive(Data data, Archive archive) async {
    final Map<String, String> contentByFileName = <String, String>{};
    for (final ArchiveFile file in archive) {
      if (file.isFile) {
        contentByFileName[MyFileSystems.getFileName(file.name).toLowerCase()] = getZipSingleFileContent(file);
      }
    }

    for (final _Table table in _tables(data)) {
      await letTheScreenPaintWhenDue();
      final String? fileContent = contentByFileName[table.csvFileName];
      if (fileContent != null) {
        table.collection.loadFromJson(convertFromRawCsvTextToListOfJSonObject(fileContent));
      }
    }
  }

  /// Extracts and returns content from a single zip archive file.
  ///
  /// Throws when the entry cannot be read: an unreadable table must fail the load,
  /// not open as an empty table that the next save would write over the real one.
  String getZipSingleFileContent(ArchiveFile file) {
    final List<int> fileBytes = file.content as List<int>;
    // Remove UTF-8 BOM if present
    return removeUtf8Bom(utf8.decode(fileBytes, allowMalformed: true));
  }

  /// Writes all the data as a CSV-ZIP archive at [filePath], replacing the file there.
  ///
  /// The previous file is kept as `<file>.bak`, and the archive is written to a temporary file first,
  /// then moved over [filePath]: on any error the original file is untouched.
  /// Pending changes stay pending: call [markAllSaved] once this succeeded.
  /// Returns null on success, else the error message.
  Future<String?> saveToZippedCsvFile(Data data, {required String filePath}) async {
    final File temporaryFile = File('$filePath$_temporaryFileSuffix');
    try {
      await temporaryFile.writeAsBytes(getCsvZipAchieveListOfInt(data), flush: true);
      _keepBackupOf(filePath);
      await temporaryFile.rename(filePath);
      return null;
    } catch (e) {
      if (temporaryFile.existsSync()) {
        temporaryFile.deleteSync();
      }
      return e.toString();
    }
  }

  /// Creates and returns CSV zip archive as list of integers.
  List<int> getCsvZipAchieveListOfInt(Data data) {
    // Create the ZIP archive
    final Archive archive = Archive();

    // Add files to the archive
    writeEachFiles(data, archive);
    // Encode the archive to a byte array
    final List<int> zipBytes = ZipEncoder().encode(archive);
    return zipBytes;
  }

  /// Writes each data collection as CSV file to the archive.
  void writeEachFiles(Data data, Archive archive) {
    for (final _Table table in _tables(data)) {
      addCsvToArchive(archive, table.csvFileName, table.collection.toCSV());
    }
  }

  /// Adds CSV content as file to the archive.
  void addCsvToArchive(
    Archive archive,
    String filename,
    String textContent,
  ) {
    final List<int> bytes = utf8.encode(textContent);
    archive.addFile(ArchiveFile(filename, bytes.length, bytes));
  }
}

/// One persisted table: its SQL name, its file name in the CSV archive, and its collection.
typedef _Table = ({String tableName, String csvFileName, MoneyObjects<DataObject> collection});

/// Matches the capital letters that start the second and later words of a table name.
final RegExp _wordStart = RegExp(r'(?<!^)[A-Z]');

/// Returns the table [tableName] of [collection]; its CSV file is the table name in snake case, e.g. rent_units.csv.
_Table _table(String tableName, MoneyObjects<DataObject> collection) => (
  tableName: tableName,
  csvFileName:
      '${tableName.replaceAllMapped(_wordStart, (Match m) => '_${m[0]}').toLowerCase()}.${SharedStrings.fileExtensionCsv}',
  collection: collection,
);

/// Returns every persisted table in load/save order, shared by SQL and CSV.
///
/// Splits must come after transactions so they attach to loaded transactions.
/// Lists the same collections as [Data.tables] (which keeps the recalculation order), so none goes unsaved.
List<_Table> _tables(Data data) {
  final List<_Table> tables = <_Table>[
    _table(SharedStrings.tableAccountAliases, data.accountAliases),
    _table(SharedStrings.tableAccounts, data.accounts),
    _table(SharedStrings.tableAliases, data.aliases),
    _table(SharedStrings.tableCategories, data.categories),
    _table(SharedStrings.tableCurrencies, data.currencies),
    _table(SharedStrings.tableInvestments, data.investments),
    _table(SharedStrings.tableLoanPayments, data.loanPayments),
    _table(SharedStrings.tableOnlineAccounts, data.onlineAccounts),
    _table(SharedStrings.tablePayees, data.payees),
    _table(SharedStrings.tableRentBuildings, data.rentBuildings),
    _table(SharedStrings.tableRentUnits, data.rentUnits),
    _table(SharedStrings.tableSecurities, data.securities),
    _table(SharedStrings.tableStockSplits, data.stockSplits),
    _table(SharedStrings.tableEvents, data.events),
    _table(SharedStrings.tableTransactions, data.transactions),
    _table(SharedStrings.tableTransactionExtras, data.transactionExtras),
    _table(SharedStrings.tableSplits, data.splits),
  ];
  assert(
    tables.map((_Table table) => table.collection).toSet().containsAll(data.tables) &&
        tables.length == data.tables.length,
  );
  return tables;
}

/// Returns every row of the table [tableName] of [db].
Future<List<Map<String, dynamic>>> _selectAll(DatabaseInterface db, String tableName) async {
  return await db.select('${SharedSqlStrings.sqlSelectAllPrefix}$tableName');
}
