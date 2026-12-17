// ignore_for_file: always_put_control_body_on_new_line

import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/csv_parser_helper.dart';
import 'package:money/helpers/file_systems_service.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/imports/formats/csv_import_view.dart';
import 'package:money/views/imports/formats/investment_csv_import_view.dart';
import 'package:money/views/imports/formats/qfx_import_view.dart';
import 'package:money/views/imports/formats/qif_import_view.dart';
import 'package:money/views/imports/formats/xlsx_import_view.dart';
import 'package:money/views/imports/shared/import_file_reader_helper.dart';
import 'package:money/views/imports/shared/transactions_text_import_view.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:path/path.dart' as path;

/// Returns the first file path whose extension is `.pdf`.
///
/// Searches through the provided file paths and returns the path of the first
/// file with a `.pdf` extension (case-insensitive). Returns `null` if no PDF
/// file is found.
String? pickFirstPdfPath(List<String> filePaths) {
  for (final String filePath in filePaths) {
    if (fileExtensionOf(filePath) == SharedStrings.fileExtensionPdf) {
      return filePath;
    }
  }
  return null;
}

/// Checks if a dropped CSV file uses the supported investment CSV schema.
///
/// Reads the specified CSV file, parses its headers, and determines if the
/// headers match the investment CSV format (checking for required headers like
/// "Run Date", "Account Number", and "Amount").
///
/// Returns `true` if the file appears to be an investment CSV export,
/// `false` otherwise or if an error occurs during reading/parsing.
Future<bool> isInvestmentCSVFile(String filePath) async {
  try {
    final File file = File(filePath);
    if (!await file.exists()) {
      return false;
    }

    final String csvContent = decodeImportFileBytes(await file.readAsBytes());
    if (csvContent.trim().isEmpty) {
      return false;
    }

    return isInvestmentCSV(parseCsvContent(csvContent).headers);
  } catch (_) {
    return false;
  }
}

/// Imports the file at [filePath] into [data] using the importer matching its extension.
///
/// The extension is read from [filePath] unless [fileExtension] is provided
/// (lower-case, without leading dot), which lets callers such as the file
/// picker resolve it from the original file name. Supports qif, qfx/ofx, xlsx,
/// csv (investment or generic, auto-detected from headers) and pdf (AI
/// import). Any other file is reported to the user as one fMoney can't import.
Future<void> importFileByPath(
  BuildContext context,
  String filePath,
  Data data, {
  String? fileExtension,
}) async {
  final String extension = fileExtension?.trim().toLowerCase() ?? fileExtensionOf(filePath);
  switch (extension) {
    case SharedStrings.fileExtensionQif:
      await importQIF(context, filePath, data);
    case SharedStrings.fileExtensionQfx:
    case SharedStrings.fileExtensionOfx:
      await importQFX(context, filePath, data);
    case SharedStrings.fileExtensionXlsx:
      await importXLSX(context, filePath, data);
    case SharedStrings.fileExtensionCsv:
      final bool isInvCSV = await isInvestmentCSVFile(filePath);
      if (!context.mounted) {
        return;
      }
      if (isInvCSV) {
        await importInvestmentCSV(context, filePath, data);
      } else {
        await importCSV(context, filePath, data);
      }
    case SharedStrings.fileExtensionPdf:
      await showImportTransactionsFromPdfUsingAi(
        context: context,
        pdfFilePath: filePath,
        data: data,
      );
    default:
      SnackBarService.displayError(
        message: AppL10n.tr(
          AppTranslationKeys.unsupportedImportFile,
          params: <String, String>{'fileName': path.basename(filePath)},
        ),
      );
  }
}

/// Handles dropped files by detecting their type and routing to appropriate importers, importing into [data].
///
/// This function processes a list of dropped file paths and routes each file to the
/// appropriate import handler based on file type detection:
/// - PDFs are handled first (if present) via PDF-to-AI import
/// - Otherwise each file is imported in order via [importFileByPath]
///   (qif, qfx/ofx, xlsx, csv; any other file is reported as one it can't import)
///
/// The [context] parameter must be mounted for the duration of the import operation.
/// If the context becomes unmounted during processing, the operation is aborted gracefully.
///
/// Example:
/// ```dart
/// DropZone(
///   onFilesDropped: (filePaths) => handleDroppedFiles(context, filePaths, data),
///   child: child,
/// )
/// ```
Future<void> handleDroppedFiles(
  BuildContext context,
  List<String> filePaths,
  Data data,
) async {
  final String? pdfPath = pickFirstPdfPath(filePaths);
  if (pdfPath != null) {
    unawaited(
      showImportTransactionsFromPdfUsingAi(
        context: context,
        pdfFilePath: pdfPath,
        data: data,
      ),
    );
    return;
  }

  unawaited(
    () async {
      for (final String filePath in filePaths) {
        if (!context.mounted) {
          return;
        }
        await importFileByPath(context, filePath, data);
      }
    }(),
  );
}
