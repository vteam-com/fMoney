import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/enable_banking_settings_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/imports/bank/enable_banking_api_exception.dart';
import 'package:money/views/imports/bank/enable_banking_service.dart';
import 'package:money/views/imports/bank/enable_banking_settings_dialog.dart';
import 'package:money/views/imports/shared/data_import_view.dart';
import 'package:money/views/imports/shared/import_row_helper.dart';
import 'package:money/widgets/dialogs/busy_dialog.dart';
import 'package:money/widgets/dialogs/single_text_input_dialog.dart';
import 'package:money/widgets/pickers/picker_panel.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Downloads recent transactions from the user's bank through their own Enable Banking application,
/// then shows them in the usual import review, where nothing is added to [data] until the user confirms.
Future<void> showImportFromEnableBanking(BuildContext context, Data data) async {
  final EnableBankingSettings settings = await EnableBankingSettings.load();
  if (!context.mounted || !await showEnableBankingSettingsDialog(context, settings) || !context.mounted) {
    return;
  }
  if (!settings.isComplete) {
    SnackBarService.displayWarning(message: AppL10n.tr(AppTranslationKeys.enableBankingSettingsIncomplete));
    return;
  }

  try {
    if (settings.sessionId.isEmpty && !await _connectBank(context, settings)) {
      return;
    }
    if (!context.mounted) {
      return;
    }
    if (settings.accounts.isEmpty) {
      SnackBarService.displayWarning(
        autoDismiss: false,
        message: AppL10n.tr(AppTranslationKeys.enableBankingNoAccounts),
      );
      return;
    }
    final EnableBankingAccount? account = await _pickAccount(context, settings.accounts);
    if (account == null) {
      return;
    }

    if (!context.mounted) {
      return;
    }
    final List<Map<String, dynamic>> transactions;
    try {
      transactions = await runWithBusyDialog(
        context,
        AppL10n.tr(AppTranslationKeys.enableBankingDownloading),
        () => EnableBankingService.fetchTransactions(settings, account),
      );
    } on EnableBankingApiException {
      // The API refused: the bank access may have expired or been revoked, so connect again on the next attempt.
      // A network failure keeps the session, since the access is likely still valid.
      settings.clearSession();
      await settings.save();
      rethrow;
    }

    final ImportData importData = EnableBankingService.toImportData(transactions);
    showSkippedRowsWarning(
      fileType: importData.fileType,
      imported: importData.entries.length,
      skipped: importData.diagnostics.skippedRows,
    );
    if (importData.entries.isEmpty) {
      SnackBarService.displayInfo(message: AppL10n.tr(AppTranslationKeys.enableBankingNoTransactions));
      return;
    }
    if (context.mounted) {
      showAndConfirmTransactionToImport(context, importData, data);
    }
  } catch (error) {
    SnackBarService.displayError(
      autoDismiss: false,
      message: AppL10n.tr(AppTranslationKeys.enableBankingError, params: <String, String>{'error': error.toString()}),
    );
  }
}

/// Opens the bank's approval page, then asks for the address the bank sent the user back to,
/// and creates a session from it; returns true once [settings] holds the new session.
Future<bool> _connectBank(BuildContext context, EnableBankingSettings settings) async {
  final Uri bankPage = await runWithBusyDialog(
    context,
    AppL10n.tr(AppTranslationKeys.enableBankingConnecting),
    () => EnableBankingService.startAuthorization(settings),
  );
  await launchUrl(bankPage);
  if (!context.mounted) {
    return false;
  }

  final Completer<String> pasted = Completer<String>();
  await showTextInputDialog(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.enableBankingPasteAddress),
    subTitle: AppL10n.tr(AppTranslationKeys.enableBankingPasteAddressHelp),
    onContinue: pasted.complete,
    onCancel: () => pasted.complete(''),
  );
  final String redirectedUrl = pasted.isCompleted ? await pasted.future : '';
  if (redirectedUrl.trim().isEmpty) {
    return false;
  }

  final String code = EnableBankingService.extractAuthorizationCode(redirectedUrl);
  if (code.isEmpty) {
    SnackBarService.displayWarning(message: AppL10n.tr(AppTranslationKeys.enableBankingNoAuthorizationCode));
    return false;
  }
  if (!context.mounted) {
    return false;
  }
  await runWithBusyDialog(
    context,
    AppL10n.tr(AppTranslationKeys.enableBankingConnecting),
    () => EnableBankingService.createSession(settings, code),
  );
  await settings.save();
  return true;
}

/// Returns the only account of [accounts], or the one the user picks, or null when they pick none.
Future<EnableBankingAccount?> _pickAccount(BuildContext context, List<EnableBankingAccount> accounts) async {
  if (accounts.length == 1) {
    return accounts.first;
  }
  final Map<String, EnableBankingAccount> accountsByLabel = <String, EnableBankingAccount>{
    for (final EnableBankingAccount account in accounts) '${account.name} ${account.iban}'.trim(): account,
  };
  EnableBankingAccount? picked;
  await showPopupSelection(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.enableBankingPickAccount),
    items: accountsByLabel.keys.toList(),
    selectedItem: '',
    onSelected: (String label) => picked = accountsByLabel[label],
  );
  return picked;
}
