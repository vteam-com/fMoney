import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/file_systems_service.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/imports/bank/enable_banking_import_view.dart';
import 'package:money/views/imports/import_file_dispatcher.dart';
import 'package:money/views/imports/investment/investment_import_view.dart';
import 'package:money/views/imports/shared/transactions_text_import_view.dart';
import 'package:money/views/imports/transfer/transfer_import_view.dart';
import 'package:money/widgets/components/grouped_row_widget.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';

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
  final String extensionFromName = fileExtensionOf(file.name);
  return extensionFromName.isNotEmpty ? extensionFromName : fileExtensionOf(file.path ?? '');
}

/// Shows wizard dialog for importing transactions from various sources into [data].
void showImportTransactionsWizard(Data data, [BuildContext? context]) {
  final BuildContext originalContext = context ?? AppRouter.context!;

  adaptiveScreenSizeDialog(
    context: originalContext, // Use original context for showing the dialog
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    title: AppL10n.tr(AppTranslationKeys.importTransactions),
    // Apple's grouped list of choices, each row opening its own import
    child: SingleChildScrollView(
      child: SectionCard(
        separated: true,
        children: <Widget>[
          GroupedRow(
            title: AppL10n.tr(AppTranslationKeys.importFromQfxQifXlsxCsvFile),
            subtitle: Text(AppL10n.tr(AppTranslationKeys.importFromQfxQifXlsxCsvDescription)),
            chevron: true,
            onTap: () {
              Navigator.of(originalContext).pop(true); // Use originalContext
              onImportFromFile(originalContext, data); // Pass original, still-mounted context
            },
          ),
          // The web build is left out: the bank API is not known to accept requests from a browser page.
          if (!kIsWeb)
            GroupedRow(
              title: AppL10n.tr(AppTranslationKeys.importFromBank),
              subtitle: Text(AppL10n.tr(AppTranslationKeys.importFromBankDescription)),
              chevron: true,
              onTap: () {
                Navigator.of(originalContext).pop(true);
                showImportFromEnableBanking(originalContext, data);
              },
            ),
          GroupedRow(
            title: AppL10n.tr(AppTranslationKeys.manualBulkTextInput),
            subtitle: Text(AppL10n.tr(AppTranslationKeys.manualBulkTextInputDescription)),
            chevron: true,
            onTap: () {
              Navigator.of(originalContext).pop(true); // Use originalContext
              showImportTransactionsFromTextInput(originalContext, data); // Use originalContext
            },
          ),
          GroupedRow(
            title: AppL10n.tr(AppTranslationKeys.recordTransfer),
            subtitle: Text(AppL10n.tr(AppTranslationKeys.addTransactionBetweenTwoAccounts)),
            chevron: true,
            onTap: () {
              Navigator.of(originalContext).pop(true); // Use originalContext
              showImportTransfer(data: data);
            },
          ),
          GroupedRow(
            title: AppL10n.tr(AppTranslationKeys.investmentTransaction),
            subtitle: Text(AppL10n.tr(AppTranslationKeys.buySellDividend)),
            chevron: true,
            onTap: () {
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
