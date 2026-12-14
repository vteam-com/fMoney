import 'dart:typed_data';

import 'package:money/data/models/data_source_model.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/money_data_io_service.dart';
import 'package:money/shared/presentation/services/money_file_format_model.dart';

/// The CSV-ZIP format (.mmcsv): one CSV file per table in a ZIP archive, rewritten whole on every save.
class CsvZipFileFormat extends MoneyFileFormat {
  /// Creates the CSV-ZIP format.
  const CsvZipFileFormat();

  @override
  String get extension => SharedStrings.fileExtensionMmcsv;

  /// Loads the archive of [source] into [data]; a missing or damaged archive throws.
  @override
  Future<bool> load(Data data, DataSource source) async {
    await MoneyDataIO().loadFromZippedCsv(data, source.filePath, source.fileBytes);
    return true;
  }

  @override
  Future<String?> saveInPlace(Data data, String filePath) async {
    final String? errorMessage = await MoneyDataIO().saveToZippedCsvFile(data, filePath: filePath);
    if (errorMessage == null) {
      MoneyDataIO().markAllSaved(data);
    }
    return errorMessage;
  }

  @override
  Future<MoneyFileBytes> toBytes(Data data) async =>
      (bytes: Uint8List.fromList(MoneyDataIO().getCsvZipAchieveListOfInt(data)), error: null);
}
