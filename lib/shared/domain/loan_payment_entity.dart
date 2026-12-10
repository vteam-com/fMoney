// ignore_for_file: unnecessary_this

import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/account_operations_interface.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';

/// Represents loan payment.
class LoanPayment extends DataObject {
  /// Constructor from a SQLite row
  factory LoanPayment.fromJson(MyJson row, AccountOperations<Account> data) {
    return LoanPayment(
      // 0
      id: row.getInt(SharedDomainStrings.domainString057, -1),
      // 1
      accountId: row.getInt(SharedDomainStrings.domainString013, -1),
      // 2
      date: row.getDate(SharedDomainStrings.domainString044),
      // 3
      principal: row.getDouble(SharedDomainStrings.domainString110),
      // 4
      interest: row.getDouble(SharedDomainStrings.domainString059),
      // 3
      memo: row.getString(SharedDomainStrings.domainString086),
      data: data,
    );
  }
  LoanPayment({
    required int id,
    required int accountId,
    required DateTime? date,
    required String memo,
    required double principal,
    required double interest,
    String reference = '',
    AccountOperations<Account>? data,
  }) {
    this.fieldId.value = id;
    this.fieldAccountId.value = accountId;
    if (data != null) {
      this.data = data;
      // after fieldAccountId is set, so the lookup uses this payment's account
      accountInstance = data.getAccount(accountId);
    }
    this.fieldDate.value = date;
    this.fieldMemo.value = memo;
    this.fieldPrincipal.value.setAmount(principal);
    this.fieldInterest.value.setAmount(interest);
    this.fieldReference.value = reference;
  }

  late AccountOperations<Account> data;

  // Not persisted
  Account? accountInstance;

  /// 1|AccountId|INT|1||0
  Field<LoanPayment, int> fieldAccountId = Field<LoanPayment, int>(
    labelKey: AppTranslationKeys.fieldAccount,
    name: SharedDomainStrings.domainString011,
    serializeName: SharedDomainStrings.domainString013,
    defaultValue: -1,
    type: FieldType.text,
    getValueForDisplay: (LoanPayment instance) => Account.getName(instance.accountInstance),
    getValueForSerialization: (LoanPayment instance) => instance.fieldAccountId.value,
  );

  FieldMoney<LoanPayment> fieldBalance = FieldMoney<LoanPayment>(
    labelKey: AppTranslationKeys.fieldBalance,
    name: SharedDomainStrings.domainString019,
    footer: FooterType.range,
    getValueForDisplay: (LoanPayment instance) => instance.fieldBalance.value.asDouble(),
  );

  /// Date
  /// 2|Date|datetime|1||0
  FieldDate<LoanPayment> fieldDate = FieldDate<LoanPayment>(
    labelKey: AppTranslationKeys.fieldDate,
    serializeName: SharedDomainStrings.domainString044,
    getValueForDisplay: (LoanPayment instance) => instance.fieldDate.value,
    getValueForSerialization: (LoanPayment instance) => dateToSqliteFormat(instance.fieldDate.value),
  );

  /// ID
  /// 0|Id|INT|1||0
  FieldId<LoanPayment> fieldId = FieldId<LoanPayment>(
    getValueForSerialization: (LoanPayment instance) => instance.uniqueId,
  );

  /// Interest
  /// 4|Interest|money|0||0
  FieldMoney<LoanPayment> fieldInterest = FieldMoney<LoanPayment>(
    labelKey: AppTranslationKeys.fieldInterest,
    serializeName: SharedDomainStrings.domainString059,
    getValueForDisplay: (LoanPayment instance) => instance.fieldInterest.value,
    getValueForSerialization: (LoanPayment instance) => instance.fieldInterest.value.asDouble(),
  );

  // 5
  // 5|Memo|nvarchar(255)|0||0
  Field<LoanPayment, String> fieldMemo = Field<LoanPayment, String>(
    labelKey: AppTranslationKeys.fieldMemo,
    type: FieldType.text,
    serializeName: SharedDomainStrings.domainString086,
    defaultValue: '',
    getValueForDisplay: (LoanPayment instance) => instance.fieldMemo.value,
  );

  /// 3
  /// 3|Principal|money|0||0
  FieldMoney<LoanPayment> fieldPrincipal = FieldMoney<LoanPayment>(
    labelKey: AppTranslationKeys.fieldPrincipal,
    serializeName: SharedDomainStrings.domainString110,
    getValueForDisplay: (LoanPayment instance) => instance.fieldPrincipal.value,
    getValueForSerialization: (LoanPayment instance) => instance.fieldPrincipal.value.asDouble(),
  );

  FieldPercentage<LoanPayment> fieldRate = FieldPercentage<LoanPayment>(
    labelKey: AppTranslationKeys.fieldRatePercent,
    name: 'Rate %',
    getValueForDisplay: (LoanPayment instance) => instance.getRate(),
  );

  FieldString<LoanPayment> fieldReference = FieldString<LoanPayment>(
    labelKey: AppTranslationKeys.fieldReference,
    name: 'Reference',
    columnWidth: ColumnWidth.largest,
    getValueForDisplay: (LoanPayment instance) => instance.fieldReference.value,
  );

  FieldMoney<LoanPayment> payment = FieldMoney<LoanPayment>(
    labelKey: AppTranslationKeys.fieldPayment,
    name: 'Payment',
    getValueForDisplay: (LoanPayment instance) => instance._totalPrincipalAndInterest,
  );

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  @override
  String getRepresentation() {
    // This can be improved
    return '${SharedDomainStrings.domainString083}$uniqueId';
  }

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<LoanPayment> _fieldDefinitionCache = FieldDefinitionCache<LoanPayment>(
    instanceFactory: _createStaticFieldInstance,
    blueprints: <FieldBlueprint<LoanPayment>>[
      FieldBlueprint<LoanPayment>(selector: (LoanPayment tmpInstance) => tmpInstance.fieldId),
      FieldBlueprint<LoanPayment>(
        selector: (LoanPayment tmpInstance) => tmpInstance.fieldDate,
        includeInColumnView: true,
      ),
      FieldBlueprint<LoanPayment>(
        selector: (LoanPayment tmpInstance) => tmpInstance.fieldAccountId,
        includeInColumnView: true,
      ),
      FieldBlueprint<LoanPayment>(
        selector: (LoanPayment tmpInstance) => tmpInstance.fieldMemo,
        includeInColumnView: true,
      ),
      FieldBlueprint<LoanPayment>(
        selector: (LoanPayment tmpInstance) => tmpInstance.fieldReference,
        includeInColumnView: true,
      ),
      FieldBlueprint<LoanPayment>(
        selector: (LoanPayment tmpInstance) => tmpInstance.payment,
        includeInEntity: false,
        includeInColumnView: true,
      ),
      FieldBlueprint<LoanPayment>(
        selector: (LoanPayment tmpInstance) => tmpInstance.fieldRate,
        includeInColumnView: true,
      ),
      FieldBlueprint<LoanPayment>(selector: (LoanPayment tmpInstance) => tmpInstance.fieldInterest),
      FieldBlueprint<LoanPayment>(
        selector: (LoanPayment tmpInstance) => tmpInstance.fieldPrincipal,
        includeInColumnView: true,
      ),
      FieldBlueprint<LoanPayment>(
        selector: (LoanPayment tmpInstance) => tmpInstance.fieldInterest,
        includeInEntity: false,
        includeInColumnView: true,
      ),
      FieldBlueprint<LoanPayment>(
        selector: (LoanPayment tmpInstance) => tmpInstance.fieldBalance,
        includeInColumnView: true,
      ),
    ],
  );

  /// Creates a lightweight static [LoanPayment] used only for field list assembly.
  static LoanPayment _createStaticFieldInstance() {
    return LoanPayment(
      id: -1,
      accountId: -1,
      date: null,
      memo: '',
      principal: 0.0,
      interest: 0.0,
      data: null, // Not used in static context
    );
  }

  /// Returns the field definitions for LoanPayment entities.
  static Fields<LoanPayment> get fields => _fieldDefinitionCache.fields;

  /// Returns the field definitions for LoanPayment column view.
  static Fields<LoanPayment> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  /// Calculates the annualized interest rate based on interest and principal change.
  double getRate() {
    final double previousBalance = this.fieldBalance.value.asDouble() - this.fieldPrincipal.value.asDouble();
    if (previousBalance == 0) {
      return 0.00;
    }

    // Calculate the monthly interest rate
    final double annualInterestRate =
        (this.fieldInterest.value.asDouble() * 12) // Convert to annual interest rate
        /
        previousBalance;

    return annualInterestRate.abs();
  }

  double get _totalPrincipalAndInterest => this.fieldPrincipal.value.asDouble() + this.fieldInterest.value.asDouble();
}
