import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/imports/bank/enable_banking_import_view.dart';
import 'package:money/views/imports/import_file_dispatcher.dart';
import 'package:money/views/imports/investment/investment_import_view.dart';
import 'package:money/views/imports/shared/transactions_text_import_view.dart';
import 'package:money/views/imports/transfer/transfer_import_view.dart';
import 'package:money/widgets/components/wizard_choice_widget.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:path/path.dart' as path;

/// Supported file extensions accepted by the transaction import file picker.
const List<String> _supportedTransactionImportFileExtensions = <String>[
  SharedStrings.fileExtensionQfx,
  SharedStrings.fileExtensionOfx,
  SharedStrings.fileExtensionQif,
  SharedStrings.fileExtensionXlsx,
  SharedStrings.fileExtensionCsv,
  SharedStrings.fileExtensionPdf,
];

/// Resolves the selected file extension from its name or falls back to its path.
String _resolveSelectedFileExtension(PlatformFile file) {
  final String extensionFromName = path.extension(file.name).trim().toLowerCase();
  if (extensionFromName.isNotEmpty) {
    return extensionFromName.startsWith('.') ? extensionFromName.substring(1) : extensionFromName;
  }

  final String filePath = file.path ?? '';
  if (filePath.isEmpty) {
    return '';
  }

  final String extensionFromPath = path.extension(filePath).trim().toLowerCase();
  if (extensionFromPath.isEmpty) {
    return '';
  }
  return extensionFromPath.startsWith('.') ? extensionFromPath.substring(1) : extensionFromPath;
}

/// Shows wizard dialog for importing transactions from various sources into [data].
void showImportTransactionsWizard(Data data, [BuildContext? context]) {
  final BuildContext originalContext = context ?? AppRouter.context!;

  adaptiveScreenSizeDialog(
    context: originalContext, // Use original context for showing the dialog
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    title: AppL10n.tr(AppTranslationKeys.importTransactions),
    child: SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: SizeForPadding.massive,
        children: <Widget>[
          gapNormal(),
          WizardChoice(
            title: AppL10n.tr(AppTranslationKeys.importFromQfxQifXlsxCsvFile),
            description: AppL10n.tr(AppTranslationKeys.importFromQfxQifXlsxCsvDescription),
            onPressed: () {
              Navigator.of(originalContext).pop(true); // Use originalContext
              onImportFromFile(originalContext, data); // Pass original, still-mounted context
            },
          ),
          // The web build is left out: the bank API is not known to accept requests from a browser page.
          if (!kIsWeb)
            WizardChoice(
              title: AppL10n.tr(AppTranslationKeys.importFromBank),
              description: AppL10n.tr(AppTranslationKeys.importFromBankDescription),
              onPressed: () {
                Navigator.of(originalContext).pop(true);
                showImportFromEnableBanking(originalContext, data);
              },
            ),
          WizardChoice(
            title: AppL10n.tr(AppTranslationKeys.manualBulkTextInput),
            description: AppL10n.tr(AppTranslationKeys.manualBulkTextInputDescription),
            onPressed: () {
              Navigator.of(originalContext).pop(true); // Use originalContext
              showImportTransactionsFromTextInput(originalContext, data); // Use originalContext
            },
          ),
          WizardChoice(
            title: AppL10n.tr(AppTranslationKeys.recordTransfer),
            description: AppL10n.tr(AppTranslationKeys.addTransactionBetweenTwoAccounts),
            onPressed: () {
              Navigator.of(originalContext).pop(true); // Use originalContext
              showImportTransfer(data: data);
            },
          ),
          WizardChoice(
            title: AppL10n.tr(AppTranslationKeys.investmentTransaction),
            description: AppL10n.tr(AppTranslationKeys.buySellDividend),
            onPressed: () {
              Navigator.of(originalContext).pop(true); // Use originalContext
              showImportInvestment(data: data);
            },
          ),
        ],
      ),
    ),
  );
}

/// Handles file selection and import from chosen file into [data].
Future<void> onImportFromFile(BuildContext context, Data data) async {
  final PlatformFile? file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: _supportedTransactionImportFileExtensions,
  );
  if (file == null || !context.mounted) {
    return;
  }

  final String? filePath = file.path;
  if (filePath == null || filePath.isEmpty) {
    return;
  }

  await importFileByPath(
    context,
    filePath,
    data,
    fileExtension: _resolveSelectedFileExtension(file),
  );
}
