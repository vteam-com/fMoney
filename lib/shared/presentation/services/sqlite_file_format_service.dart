import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:money/data/models/data_source_model.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/money_data_io_service.dart';
import 'package:money/shared/presentation/services/money_file_format_model.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The SQLite format (.mmdb): only the changed rows are written when saving in place.
class SqliteFileFormat extends MoneyFileFormat {
  /// Creates the SQLite format.
  const SqliteFileFormat();

  @override
  String get extension => SharedStrings.fileExtensionMmdb;

  @override
  Future<bool> load(Data data, DataSource source) =>
      MoneyDataIO().loadFromSql(data, filePath: source.filePath, fileBytes: source.fileBytes);

  @override
  Future<String?> saveInPlace(Data data, String filePath) async {
    String? errorMessage;
    await MoneyDataIO().saveToSql(
      data,
      filePath: filePath,
      onSaveCompleted: (bool success, String message) => errorMessage = success ? null : message,
    );
    return errorMessage;
  }

  /// Writes all of [data] into a new SQLite file in the temporary folder (in the page on the web) and returns its
  /// bytes.
  @override
  Future<MoneyFileBytes> toBytes(Data data) async {
    if (kIsWeb) {
      return MoneyDataIO().writeAllToNewSqlFile(data, filePath: '');
    }
    final Directory temporaryFolder = await getTemporaryDirectory();
    final String temporaryPath = p.join(
      temporaryFolder.path,
      'fmoney_${DateTime.now().millisecondsSinceEpoch}$extension',
    );
    try {
      return await MoneyDataIO().writeAllToNewSqlFile(data, filePath: temporaryPath);
    } finally {
      final File temporaryFile = File(temporaryPath);
      if (temporaryFile.existsSync()) {
        temporaryFile.deleteSync();
      }
    }
  }
}
