import 'package:money/helpers/file_systems_service.dart';
import 'package:money/shared/presentation/services/csv_zip_file_format_service.dart';
import 'package:money/shared/presentation/services/money_file_format_model.dart';
import 'package:money/shared/presentation/services/sqlite_file_format_service.dart';

/// The SQLite format (.mmdb), used for new files.
const MoneyFileFormat sqliteFileFormat = SqliteFileFormat();

/// The CSV-ZIP format (.mmcsv).
const MoneyFileFormat csvZipFileFormat = CsvZipFileFormat();

/// Every format a money file can be stored in.
const List<MoneyFileFormat> moneyFileFormats = <MoneyFileFormat>[sqliteFileFormat, csvZipFileFormat];

/// Returns the format of [filePath], from its extension in any case, or null when it is no money file.
MoneyFileFormat? moneyFileFormatOf(String filePath) {
  final String extension = '.${fileExtensionOf(filePath)}';
  for (final MoneyFileFormat format in moneyFileFormats) {
    if (format.extension == extension) {
      return format;
    }
  }
  return null;
}
