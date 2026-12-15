// ignore: fcheck_layers
// Layers: a transfer and its two transactions reference each other.
import 'dart:ui' show TextAlign;

import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';

const int _dateSpreadThresholdDays = 2;

/// Represents transfer.
class Transfer extends DataObject {
  Transfer({
    required this.id,
    required this.source,
    required this.isOrphan,
    this.relatedTransaction,
    this.sourceSplit,
    this.relatedSplit,
  }) {
    // body of constructor
  }

  factory Transfer.fromJson(MyJson _ /* json */) {
    return Transfer(id: unsetId, source: null, isOrphan: true);
  }

  final num id; // used when the transfer is part of a split
  final bool isOrphan;
  final TransactionSplit? relatedSplit; // the related split, if it is a transfer in a split.
  final Transaction? relatedTransaction; // the related transaction
  final Transaction? source; // the source of the transfer.
  final TransactionSplit? sourceSplit; // the source split, if it is a transfer in a split.

  /// Status
  FieldString<Transfer> fieldAccountStatusDestination = FieldString<Transfer>(
    labelKey: AppTranslationKeys.fieldReceiverStatus,
    name: 'RS',
    align: TextAlign.center,
    columnWidth: ColumnWidth.nano,
    getValueForDisplay: (Transfer instance) => transactionStatusToLetter(
      instance.relatedTransaction!.fieldStatus.value,
    ),
  );

  /// memo
  FieldString<Transfer> fieldMemoDestination = FieldString<Transfer>(
    labelKey: AppTranslationKeys.fieldRecipientMemo,
    name: 'Recipient memo',
    columnWidth: ColumnWidth.largest,
    getValueForDisplay: (Transfer instance) => instance.getMemoDestination(),
  );

  /// Account
  Field<Transfer, int> fieldReceiverAccountId = Field<Transfer, int>(
    labelKey: AppTranslationKeys.fieldRecipientAccount,
    type: FieldType.text,
    name: 'Recipient account',
    defaultValue: unsetId,
    getValueForDisplay: (Transfer instance) => instance.receiverAccountName,
  );

  //
  // RECEIVED
  //

  /// Date received
  FieldDate<Transfer> fieldReceiverTransactionDate = FieldDate<Transfer>(
    labelKey: AppTranslationKeys.fieldDateReceived,
    name: 'Date Received',
    getValueForDisplay: (Transfer instance) => instance.receiverTransactionDate,
  );

  /// Account
  Field<Transfer, int> fieldSenderAccountId = Field<Transfer, int>(
    labelKey: AppTranslationKeys.fieldSender,
    type: FieldType.text,
    name: 'Sender',
    defaultValue: unsetId,
    getValueForDisplay: (Transfer instance) => instance.senderAccountName,
  );

  //
  // SENDER
  //
  FieldDate<Transfer> fieldSenderTransactionDate = FieldDate<Transfer>(
    labelKey: AppTranslationKeys.fieldSentOn,
    name: 'Sent on',
    getValueForDisplay: (Transfer instance) => instance.geSenderTransactionDate(),
  );

  /// memo
  FieldString<Transfer> fieldSenderTransactionMemo = FieldString<Transfer>(
    labelKey: AppTranslationKeys.fieldSenderMemo,
    name: 'Sender memo',
    columnWidth: ColumnWidth.largest,
    getValueForDisplay: (Transfer instance) => instance.getMemoSource(),
  );

  /// Status
  FieldString<Transfer> fieldSenderTransactionStatus = FieldString<Transfer>(
    labelKey: AppTranslationKeys.fieldSenderStatus,
    name: 'SS',
    align: TextAlign.center,
    columnWidth: ColumnWidth.nano,
    getValueForDisplay: (Transfer instance) => transactionStatusToLetter(
      instance.source!.fieldStatus.value,
    ),
  );

  /// Transfer amount
  FieldMoney<Transfer> fieldTransactionAmount = FieldMoney<Transfer>(
    labelKey: AppTranslationKeys.fieldAmount,
    name: SharedDomainStrings.domainString017,
    columnWidth: ColumnWidth.small,
    getValueForDisplay: (Transfer instance) => instance.source!.fieldAmount.value,
  );

  ///
  /// Common
  ///

  /// Troubleshoot
  FieldString<Transfer> fieldTroubleshoot = FieldString<Transfer>(
    labelKey: AppTranslationKeys.fieldTroubleshoot,
    name: 'Troubleshoot',
    getValueForDisplay: (Transfer instance) => instance.getTroubleshoot(),
  );

  @override
  int get uniqueId => source!.uniqueId;

  /// Transfers derive their id from [source] and cannot be re-identified.
  @override
  set uniqueId(int value) => throw UnsupportedError(SharedStrings.errorTransferUniqueIdIsDerived);

  static final FieldDefinitionCache<Transfer> _fieldDefinitionCache = FieldDefinitionCache<Transfer>(
    instanceFactory: () => Transfer.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<Transfer>>[
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldSenderTransactionDate,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldSenderAccountId,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldSenderTransactionStatus,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldSenderTransactionMemo,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldReceiverTransactionDate,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldReceiverAccountId,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldAccountStatusDestination,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldMemoDestination,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldTroubleshoot,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transfer>(
        selector: (Transfer tmp) => tmp.fieldTransactionAmount,
        includeInColumnView: true,
      ),
    ],
  );

  /// Returns the number of days between the sending and receiving transaction dates.
  int dateSpreadBetweenSendingAndReceiving() {
    final DateTime dateSent = geSenderTransactionDate() ?? DateTime.now();
    final DateTime dateReceived = getReceivedDateOrToday();
    return dateReceived.difference(dateSent).inDays;
  }

  /// Returns the field definitions for Transfer column view.
  static Fields<Transfer> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  //---------------------------------------------
  /// Dates
  DateTime? geSenderTransactionDate() {
    return source!.fieldDateTime.value;
  }

  /// Returns a memo string for the destination side of the transfer.
  String getMemoDestination() {
    String memos = source!.fieldTransferSplit.value == unsetId ? '' : '[Split:${source!.fieldTransferSplit.value}] ';
    if (relatedTransaction != null) {
      memos += relatedTransaction!.fieldMemo.value;
    }
    return memos;
  }

  /// Returns the memo from the source transaction.
  String getMemoSource() {
    return source!.fieldMemo.value;
  }

  /// Returns the receiver transaction date or today if missing.
  DateTime getReceivedDateOrToday() {
    return receiverTransactionDate ?? DateTime.now();
  }

  /// Returns a troubleshooting status string (orphan/date spread).
  String getTroubleshoot() {
    String status = '';
    if (isOrphan) {
      status += SharedDomainStrings.domainString101;
    }
    final int dateSpread = dateSpreadBetweenSendingAndReceiving().abs();

    if (dateSpread > _dateSpreadThresholdDays) {
      if (status.isNotEmpty) {
        status += ', ';
      }
      status += '$dateSpread${SharedDomainStrings.domainString003}';
    }
    return status;
  }

  /// Returns the receiver account, if available.
  Account? get receiverAccount => relatedTransaction?.instanceOfAccount;

  /// Returns the receiver account name or a placeholder if missing.
  String get receiverAccountName => receiverAccount?.fieldName.value ?? SharedDomainStrings.domainString009;

  /// Returns the receiver transaction, if available.
  Transaction? get receiverTransaction => relatedTransaction;

  /// Returns the receiver transaction date, if available.
  DateTime? get receiverTransactionDate {
    if (relatedTransaction != null) {
      return relatedTransaction!.fieldDateTime.value;
    }
    return null;
  }

  //---------------------------------------------

  //---------------------------------------------
  // Sender Account
  /// Returns the sender account, if available.
  Account? get senderAccount {
    return senderTransaction?.instanceOfAccount;
  }

  //---------------------------------------------
  // Account Names
  /// Returns the sender account name or a placeholder if missing.
  String get senderAccountName {
    return senderAccount?.fieldName.value ?? SharedDomainStrings.domainString009;
  }

  //---------------------------------------------
  // Transactions
  /// Returns the sender (source) transaction.
  Transaction? get senderTransaction {
    return source;
  }
}

// NOTE: we do not support a transfer from one split to another split, this is a pretty unlikely scenario,
// although it would be possible, if you withdraw 500 cash from one account, then combine $100 of that with
// a check for $200 in a single deposit, then the $100 is split on the source as a "transfer" to the
// deposited account, and the $300 deposit is split between the cash and the check.  Like I said, pretty unlikely.
