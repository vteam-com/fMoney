import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

/// Decodes [bytes] as UTF-8, falling back to Latin-1 for legacy bank files.
String decodeImportFileBytes(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return latin1.decode(bytes, allowInvalid: true);
  }
}

/// Reads [filePath] as text with [decodeImportFileBytes].
/// Shows an error and returns null when the file cannot be read.
Future<String?> readImportFileAsText(String filePath) async {
  try {
    return decodeImportFileBytes(await File(filePath).readAsBytes());
  } catch (error) {
    AppLogger.error(module: 'import_file_reader_helper', operation: 'readImportFileAsText', error: error);
    SnackBarService.displayError(
      autoDismiss: false,
      message: AppL10n.tr(
        AppTranslationKeys.importUnableToReadFile,
        params: <String, String>{'error': error.toString()},
      ),
    );
    return null;
  }
}

/// Reads [filePath] as text with [readImportFileAsText]; returns null when the file cannot be read, when [context]
/// is gone once it is read, or, after warning the user, when it holds only blanks.
Future<String?> readNonEmptyImportText(BuildContext context, String filePath) async {
  final String? text = await readImportFileAsText(filePath);
  if (text == null || !context.mounted) {
    return null;
  }
  if (text.trim().isEmpty) {
    SnackBarService.displayWarning(message: AppL10n.tr(AppTranslationKeys.csvFileEmpty));
    return null;
  }
  return text;
}
