import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/account_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/imports/shared/data_import_view.dart';
import 'package:money/views/imports/shared/import_file_reader_helper.dart';
import 'package:money/views/imports/shared/import_row_helper.dart';

/// Imports QFX file and processes transactions from file path into [data].
Future<bool> importQFX(
  BuildContext context,
  String filePath,
  Data data,
) async {
  final String? text = await readImportFileAsText(filePath);
  if (text == null) {
    return false;
  }
  if (!context.mounted) {
    return false;
  }

  importQfxFromString(context, text, data);

  return true;
}

/// Processes QFX data from string content and imports transactions into [data].
void importQfxFromString(BuildContext? context, String text, Data data) {
  final String ofx = getStringDelimitedStartEndTokens(text, '<OFX>', '</OFX>');

  final OfxBankInfo bankInfo = OfxBankInfo.fromOfx(ofx);

  final AccountType? accountType = getAccountTypeFromText(bankInfo.accountType);

  final ImportData importData = ImportData();
  // An empty ACCTID must not match an account without an account number; let the user pick instead.
  importData.account = bankInfo.accountId.trim().isEmpty
      ? null
      : data.accounts.findByIdAndType(
          bankInfo.accountId,
          accountType,
        );
  importData.accountType = accountType;
  importData.entries = getTransactionFromOFX(ofx, diagnostics: importData.diagnostics);
  importData.fileType = SharedStrings.fileTypeQfx;
  if (context != null) {
    presentImportData(context, importData, data);
  }
}

/// Represents ofx bank info.
class OfxBankInfo {
  String accountId = '';
  String accountType = '';
  String id = '';

  /// Parses OFX bank information from OFX string content.
  static OfxBankInfo fromOfx(String ofx) {
    // start with this
    // <BANKACCTFROM><BANKID>123456<ACCTID>00001 99-55555<ACCTTYPE>SAVINGS</BANKACCTFROM>
    // final String bankInfoText = getStringContentBetweenTwoTokens(
    //   ofx,
    //   '<BANKACCTFROM>',
    //   '</BANKACCTFROM>',
    // );

    // Now we should have just this
    // <BANKID>123456<ACCTID>00001 99-55555<ACCTTYPE>SAVINGS
    final OfxBankInfo bankInfo = OfxBankInfo();
    bankInfo.id = findAndGetValueOf(ofx, SharedStrings.ofxTagBankId, bankInfo.id);
    bankInfo.accountId = findAndGetValueOf(ofx, SharedStrings.ofxTagAccountId, bankInfo.accountId);
    bankInfo.accountType = findAndGetValueOf(
      ofx,
      SharedStrings.ofxTagAccountType,
      bankInfo.accountType,
    );
    return bankInfo;
  }
}

/// Parses OFX string content and returns list of transaction entries.
/// Skipped transactions are counted in [diagnostics] when provided.
List<ImportEntry> getTransactionFromOFX(String rawOfx, {ImportDiagnostics? diagnostics}) {
  if (rawOfx.isNotEmpty) {
    // Remove all LN/CR
    final String ofx = getNormalizedValue(rawOfx);

    String bankTransactionLit = getStringContentBetweenTwoTokens(
      ofx,
      '<BANKTRANLIST>',
      '</BANKTRANLIST>',
    );

    bankTransactionLit = bankTransactionLit.replaceAll(
      SharedStrings.ofxCloseStatementTransaction,
      SharedStrings.ofxCloseStatementTransactionLine,
    );
    final List<String> lines = LineSplitter.split(bankTransactionLit).toList();

    final List<ImportEntry> qfxTransactions = parseQFXTransactions(lines, diagnostics: diagnostics);
    return qfxTransactions;
  }

  return <ImportEntry>[];
}

/// Parses QFX transaction lines into ImportEntry objects.
/// Transactions with an unreadable amount or date are skipped and counted in [diagnostics] when provided.
List<ImportEntry> parseQFXTransactions(List<String> lines, {ImportDiagnostics? diagnostics}) {
  final List<ImportEntry> transactions = <ImportEntry>[];

  for (String line in lines) {
    line = getNormalizedValue(line);

    final String rawTransactionText = getStringContentBetweenTwoTokens(
      line,
      SharedStrings.ofxOpenStatementTransaction,
      SharedStrings.ofxCloseStatementTransaction,
    );

    if (rawTransactionText.isNotEmpty) {
      final String rawAmount = findAndGetValueOf(rawTransactionText, SharedStrings.ofxTagTransactionAmount, '0.00');
      final double? amount = parseAmountFlexible(rawAmount);
      if (amount == null) {
        AppLogger.warning(
          module: 'qfx_import_view',
          operation: 'loadQfxTransactions',
          message: 'Skipping QFX transaction with malformed amount: $rawAmount',
        );
        diagnostics?.incrementSkipped(importSkipReasonInvalidAmount);
        continue;
      }
      final String rawDate = findAndGetValueOf(rawTransactionText, SharedStrings.ofxTagDatePosted, '');
      final DateTime? date = parseOfxDate(rawDate);
      if (date == null) {
        AppLogger.warning(
          module: 'qfx_import_view',
          operation: 'loadQfxTransactions',
          message: 'Skipping QFX transaction with malformed date: $rawDate',
        );
        diagnostics?.incrementSkipped(importSkipReasonInvalidDate);
        continue;
      }
      final ImportEntry currentTransaction = ImportEntry(
        type: findAndGetValueOf(rawTransactionText, SharedStrings.ofxTagTransactionType, ''),
        date: date,
        amount: amount,
        name: findAndGetValueOf(rawTransactionText, SharedStrings.ofxTagName, ''),
        fitid: findAndGetValueOf(rawTransactionText, SharedStrings.ofxTagFitId, ''),
        memo: findAndGetValueOf(rawTransactionText, SharedStrings.ofxTagMemo, ''),
        number: findAndGetValueOf(rawTransactionText, SharedStrings.ofxTagCheckNumber, ''),
      );
      transactions.add(currentTransaction);
    }
  }

  return transactions;
}

/// Finds and returns value between token and closing tag, or default if not found.
String findAndGetValueOf(
  String line,
  String tokenTextToFind,
  String valueIfNotFound,
) {
  final int position = line.indexOf(tokenTextToFind);
  if (position != -1) {
    final String tokenStartingLine = line.substring(position);
    return getValuePortion(tokenStartingLine);
  }
  return valueIfNotFound;
}

/// Extracts value portion from line starting after '>' character.
String getValuePortion(String line) {
  final int startIndexOfValue = line.indexOf('>') + 1;
  String lineContent = line.substring(startIndexOfValue);

  // Find the end of the value
  int end = lineContent.indexOf('<');
  if (end == -1) {
    end = lineContent.indexOf('\n');
  }
  if (end != -1) {
    lineContent = lineContent.substring(0, end);
  }
  return getNormalizedValue(lineContent);
}
