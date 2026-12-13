// ignore_for_file: unnecessary_this
import 'dart:ui' show TextAlign;

import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';
import 'package:money/shared/domain/rental_category_role_enum.dart';
import 'package:money/shared/domain/rental_pnl_model.dart';
import 'package:money/shared/domain/rental_unit_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';

/*
    SQLite table definition

     0|Id|INT|0||1
     1|Name|nvarchar(255)|1||0
     2|Address|nvarchar(255)|0||0
     3|PurchasedDate|datetime|0||0
     4|PurchasedPrice|money|0||0
     5|LandValue|money|0||0
     6|EstimatedValue|money|0||0
     7|OwnershipName1|nvarchar(255)|0||0
     8|OwnershipName2|nvarchar(255)|0||0
     9|OwnershipPercentage1|money|0||0
    10|OwnershipPercentage2|money|0||0
    11|Note|nvarchar(255)|0||0
    12|CategoryForTaxes|INT|0||0
    13|CategoryForIncome|INT|0||0
    14|CategoryForInterest|INT|0||0
    15|CategoryForRepairs|INT|0||0
    16|CategoryForMaintenance|INT|0||0
    17|CategoryForManagement|INT|0||0
   */
/// Represents rent building.
class RentBuilding extends DataObject {
  factory RentBuilding.fromJson(MyJson row, [TransactionData? data]) {
    final RentBuilding instance = RentBuilding();
    if (data != null) {
      instance.data = data;
    }

    instance.fieldId.value = row.getInt(SharedDomainStrings.domainString057, -1);
    instance.fieldName.value = row.getString(SharedDomainStrings.domainString088);
    instance.fieldAddress.value = row.getString(SharedDomainStrings.domainString015);
    instance.fieldPurchasedDate.value = row.getDate(
      SharedDomainStrings.domainString111,
      defaultIfNotFound: DateTime.now(),
    );
    instance.fieldPurchasedPrice.value.setAmount(
      row.getDouble(SharedDomainStrings.domainString112),
    );
    instance.fieldLandValue.value.setAmount(row.getDouble(SharedDomainStrings.domainString077));
    instance.fieldEstimatedValue.value.setAmount(
      row.getDouble(SharedDomainStrings.domainString049),
    );
    instance.fieldOwnershipName1.value = row.getString('OwnershipName1');
    instance.fieldOwnershipName2.value = row.getString('OwnershipName2');
    instance.fieldOwnershipPercentage1.value = row.getDouble(
      'OwnershipPercentage1',
    );
    instance.fieldOwnershipPercentage2.value = row.getDouble(
      'OwnershipPercentage2',
    );

    for (final RentalCategoryRole role in RentalCategoryRole.values) {
      instance.categoryFieldOf(role).value = row.getInt(role.columnName, -1);
    }

    instance.note.value = row.getString(SharedDomainStrings.domainString091);

    return instance;
  }
  RentBuilding();

  late TransactionData data;

  /// CategoryForIncome
  // 13    CategoryForIncome          money
  final FieldInt<RentBuilding> categoryForIncome = _categoryFieldFor(RentalCategoryRole.income);

  /// CategoryForInterest
  // 14    CategoryForInterest          money
  final FieldInt<RentBuilding> categoryForInterest = _categoryFieldFor(RentalCategoryRole.interest);

  /// CategoryForMaintenance
  // 16    CategoryForMaintenance          money
  final FieldInt<RentBuilding> categoryForMaintenance = _categoryFieldFor(RentalCategoryRole.maintenance);

  /// CategoryForManagement
  // 17    CategoryForManagement          money
  final FieldInt<RentBuilding> categoryForManagement = _categoryFieldFor(RentalCategoryRole.management);

  /// CategoryForRepairs
  // 15    CategoryForRepairs          money
  final FieldInt<RentBuilding> categoryForRepairs = _categoryFieldFor(RentalCategoryRole.repairs);

  /// CategoryForTaxes
  // 12    CategoryForTaxes          money
  final FieldInt<RentBuilding> categoryForTaxes = _categoryFieldFor(RentalCategoryRole.taxes);

  /// Category ids of each role's category tree, see [updateCategoryTreeIds].
  final Map<RentalCategoryRole, List<int>> _categoryTreeIds = <RentalCategoryRole, List<int>>{};

  DateRange dateRangeOfOperation = DateRange();

  /// Address
  // 2    Address                 nvarchar(255)  0                    0
  FieldString<RentBuilding> fieldAddress = FieldString<RentBuilding>(
    labelKey: AppTranslationKeys.fieldAddress,
    serializeName: SharedDomainStrings.domainString015,
    getValueForDisplay: (RentBuilding instance) => instance.fieldAddress.value,
  );

  /// Currency
  FieldString<RentBuilding> fieldCurrency = FieldString<RentBuilding>(
    labelKey: AppTranslationKeys.fieldCurrency,
    name: SharedDomainStrings.domainString042,
    type: FieldType.widget,
    align: TextAlign.center,
    columnWidth: ColumnWidth.nano,
    getValueForReading: (RentBuilding instance) => instance.getCurrencyOfAssociatedAccount(),
    getValueForDisplay: (RentBuilding instance) => instance.getCurrencyOfAssociatedAccount(),
  );

  /// EstimatedValue
  // 6    EstimatedValue          money
  FieldMoney<RentBuilding> fieldEstimatedValue = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldEstimatedValue,
    serializeName: SharedDomainStrings.domainString049,
    getValueForDisplay: (RentBuilding instance) => instance.fieldEstimatedValue.value,
    getValueForSerialization: (RentBuilding instance) => instance.fieldEstimatedValue.value.asDouble(),
    setValue: (RentBuilding instance, dynamic value) => instance.fieldEstimatedValue.setAmount(value),
  );

  /// Expenses
  FieldMoney<RentBuilding> fieldExpense = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldExpenses,
    name: 'Expenses',
    getValueForDisplay: (RentBuilding instance) => AmountModel(amount: instance.lifeTimePnL.expenses),
  );

  /// ID
  // 0    Id                      INT            0                    1
  FieldId<RentBuilding> fieldId = FieldId<RentBuilding>(
    getValueForSerialization: (RentBuilding instance) => instance.uniqueId,
  );

  /// LandValue
  // 5    LandValue          money
  FieldMoney<RentBuilding> fieldLandValue = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldLandValue,
    serializeName: SharedDomainStrings.domainString077,
    getValueForDisplay: (RentBuilding instance) => instance.fieldLandValue.value,
    getValueForSerialization: (RentBuilding instance) => instance.fieldLandValue.value.asDouble(),
    setValue: (RentBuilding instance, dynamic value) => instance.fieldLandValue.setAmount(value),
  );

  /// Expenses-Interest
  FieldMoney<RentBuilding> fieldLifeTimeExpenseInterest = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldExpenseInterest,
    name: '  Expense-Interest',
    getValueForDisplay: (RentBuilding instance) => AmountModel(
      amount: instance.lifeTimePnL.expenseInterest,
    ),
  );

  /// Expenses-Maintenance
  FieldMoney<RentBuilding> fieldLifeTimeExpenseMaintenance = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldExpenseMaintenance,
    name: '  Expense-Maintenance',
    getValueForDisplay: (RentBuilding instance) => AmountModel(
      amount: instance.lifeTimePnL.expenseMaintenance,
    ),
  );

  /// Expenses-Management
  FieldMoney<RentBuilding> fieldLifeTimeExpenseManagement = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldExpenseManagement,
    name: '  Expense-Management',
    getValueForDisplay: (RentBuilding instance) => AmountModel(
      amount: instance.lifeTimePnL.expenseManagement,
    ),
  );

  /// Expenses-Repair
  FieldMoney<RentBuilding> fieldLifeTimeExpenseRepair = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldExpenseRepair,
    name: '  Expense-Repair',
    getValueForDisplay: (RentBuilding instance) => AmountModel(
      amount: instance.lifeTimePnL.expenseRepairs,
    ),
  );

  /// Expenses-Taxes
  FieldMoney<RentBuilding> fieldLifeTimeExpenseTaxes = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldExpenseTaxes,
    name: '  Expense-Taxes',
    getValueForDisplay: (RentBuilding instance) => AmountModel(
      amount: instance.lifeTimePnL.expenseTaxes,
    ),
  );

  /// Name
  // 1    Name                    nvarchar(255)  1                    0
  FieldString<RentBuilding> fieldName = FieldString<RentBuilding>(
    labelKey: AppTranslationKeys.fieldName,
    serializeName: SharedDomainStrings.domainString088,
    getValueForDisplay: (RentBuilding instance) => instance.fieldName.value,
  );

  /// OwnershipName1
  // 7    OwnershipName1          money
  FieldString<RentBuilding> fieldOwnershipName1 = FieldString<RentBuilding>(
    labelKey: AppTranslationKeys.fieldOwnershipName1,
    serializeName: 'OwnershipName1',
    getValueForDisplay: (RentBuilding instance) => instance.fieldOwnershipName1.value,
  );

  /// OwnershipName2
  // 8    OwnershipName2          money
  FieldString<RentBuilding> fieldOwnershipName2 = FieldString<RentBuilding>(
    labelKey: AppTranslationKeys.fieldOwnershipName2,
    serializeName: 'OwnershipName2',
    getValueForDisplay: (RentBuilding instance) => instance.fieldOwnershipName2.value,
  );

  /// OwnershipPercentage1
  // 9    OwnershipPercentage1          money
  FieldDouble<RentBuilding> fieldOwnershipPercentage1 = FieldDouble<RentBuilding>(
    labelKey: AppTranslationKeys.fieldOwnershipPercentage1,
    serializeName: 'OwnershipPercentage1',
    getValueForDisplay: (RentBuilding instance) => instance.fieldOwnershipPercentage1.value,
  );

  /// OwnershipPercentage2
  // 10    OwnershipPercentage2          money
  FieldDouble<RentBuilding> fieldOwnershipPercentage2 = FieldDouble<RentBuilding>(
    labelKey: AppTranslationKeys.fieldOwnershipPercentage2,
    serializeName: 'OwnershipPercentage2',
    getValueForDisplay: (RentBuilding instance) => instance.fieldOwnershipPercentage2.value,
  );

  /// Profit
  FieldMoney<RentBuilding> fieldProfit = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldProfit,
    name: 'Profit',
    getValueForDisplay: (RentBuilding instance) => AmountModel(amount: instance.lifeTimePnL.profit),
  );

  /// PurchasedDate
  // 3    PurchasedDate           datetime       0                    0
  FieldDate<RentBuilding> fieldPurchasedDate = FieldDate<RentBuilding>(
    labelKey: AppTranslationKeys.fieldPurchasedDate,
    name: 'Purchased Date',
    serializeName: SharedDomainStrings.domainString111,
    getValueForDisplay: (RentBuilding instance) => dateToIso8601OrDefaultString(
      instance.fieldPurchasedDate.value,
    ),
    getValueForSerialization: (RentBuilding instance) => dateToSqliteFormat(instance.fieldPurchasedDate.value),
  );

  /// PurchasedPrice
  // 4    PurchasedPrice          money
  FieldMoney<RentBuilding> fieldPurchasedPrice = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldPurchasedPrice,
    name: 'Purchased Price',
    serializeName: SharedDomainStrings.domainString112,
    getValueForDisplay: (RentBuilding instance) => instance.fieldPurchasedPrice.value,
    getValueForSerialization: (RentBuilding instance) => instance.fieldPurchasedPrice.value.asDouble(),
  );

  /// Revenue
  FieldMoney<RentBuilding> fieldRevenue = FieldMoney<RentBuilding>(
    labelKey: AppTranslationKeys.fieldRevenue,
    name: 'Revenue',
    getValueForDisplay: (RentBuilding instance) => AmountModel(amount: instance.lifeTimePnL.income),
  );

  FieldInt<RentBuilding> fieldTransactionsForExpenses = FieldInt<RentBuilding>(
    labelKey: AppTranslationKeys.fieldExpenseTransactionCount,
    name: 'E#',
    getValueForDisplay: (RentBuilding instance) => instance.fieldTransactionsForExpenses.value,
  );

  FieldInt<RentBuilding> fieldTransactionsForIncomes = FieldInt<RentBuilding>(
    labelKey: AppTranslationKeys.fieldIncomeTransactionCount,
    name: 'I#',
    getValueForDisplay: (RentBuilding instance) => instance.fieldTransactionsForIncomes.value,
  );

  /// Profit and loss over every year of operation, recomputed by [RentBuildings.cumulateTransactions].
  RentalPnL lifeTimePnL = RentalPnL(date: DateTime.now());

  /// Note
  // 11    Note          money
  FieldString<RentBuilding> note = FieldString<RentBuilding>(
    labelKey: AppTranslationKeys.fieldNote,
    serializeName: SharedDomainStrings.domainString091,
    getValueForDisplay: (RentBuilding instance) => instance.note.value,
  );

  Map<int, RentalPnL> pnlOverYears = <int, RentalPnL>{};
  List<RentUnit> units = <RentUnit>[];

  Account? account;

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<RentBuilding> _fieldDefinitionCache = FieldDefinitionCache<RentBuilding>(
    instanceFactory: () => RentBuilding.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<RentBuilding>>[
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldId),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldName, includeInColumnView: true),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldAddress,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldCurrency,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldPurchasedDate),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldPurchasedPrice),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldLandValue,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldEstimatedValue,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldOwnershipName1),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldOwnershipPercentage1),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldOwnershipName2),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldOwnershipPercentage2),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.categoryForIncome),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.categoryForInterest),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.categoryForManagement),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.categoryForMaintenance),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.categoryForRepairs),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.categoryForTaxes),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.note),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldTransactionsForIncomes,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldRevenue, includeInColumnView: true),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldTransactionsForExpenses,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldExpense, includeInColumnView: true),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldLifeTimeExpenseInterest,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldLifeTimeExpenseMaintenance,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldLifeTimeExpenseManagement,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldLifeTimeExpenseRepair,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(
        selector: (RentBuilding tmp) => tmp.fieldLifeTimeExpenseTaxes,
        includeInColumnView: true,
      ),
      FieldBlueprint<RentBuilding>(selector: (RentBuilding tmp) => tmp.fieldProfit, includeInColumnView: true),
    ],
  );

  /// Attempts to associate this rental with an account by looking for the first matching income transaction.
  void associateAccountToBuilding() {
    final Transaction? firstTransactionForThisBuilding = data
        .getTransactions(includeDeleted: true)
        .firstWhereOrNull(
          (Transaction t) => categoryTreeIdsOf(RentalCategoryRole.income).contains(t.fieldCategoryId.value),
        );
    if (firstTransactionForThisBuilding != null) {
      this.account = firstTransactionForThisBuilding.instanceOfAccount;
    }
  }

  /// Updates year-based and lifetime profit-and-loss using the given transaction.
  void cumulatePnL(Transaction t) {
    final int transactionCategoryId = t.fieldCategoryId.value;

    if (this.isTransactionOrSplitAssociatedWithThisRental(t)) {
      final int year = t.fieldDateTime.value!.year;

      RentalPnL? pnl = pnlOverYears[year];
      if (pnl == null) {
        pnl = RentalPnL(
          date: t.fieldDateTime.value!,
          currency: getCurrencyOfAssociatedAccount(),
        );

        if (this.fieldOwnershipName1.value.isNotEmpty) {
          final String name = '${this.fieldOwnershipName1.value} (${fieldOwnershipPercentage1.value}%)';
          pnl.distributions[name] = this.fieldOwnershipPercentage1.value;
        }

        if (this.fieldOwnershipName2.value.isNotEmpty) {
          final String name = '${this.fieldOwnershipName2.value} (${fieldOwnershipPercentage2.value}%)';
          pnl.distributions[name] = this.fieldOwnershipPercentage2.value;
        }

        pnlOverYears[year] = pnl;
      }

      if (t.isSplit) {
        for (final TransactionSplit split in t.splits) {
          cumulatePnLValues(
            pnl,
            split.fieldCategoryId.value,
            split.fieldAmount.value.asDouble(),
          );
        }
      } else {
        cumulatePnLValues(
          pnl,
          transactionCategoryId,
          t.fieldAmount.value.asDouble(),
        );
      }
    }
  }

  /// Applies a single income/expense amount to the correct PnL buckets.
  void cumulatePnLValues(RentalPnL pnl, int categoryId, double amount) {
    for (final RentalCategoryRole role in RentalCategoryRole.values) {
      if (categoryTreeIdsOf(role).contains(categoryId)) {
        if (role.isExpense) {
          fieldTransactionsForExpenses.value++;
        } else {
          fieldTransactionsForIncomes.value++;
        }
        pnl.add(role, amount);
      }
    }
  }

  /// Returns the field holding the category id of [role].
  FieldInt<RentBuilding> categoryFieldOf(RentalCategoryRole role) => switch (role) {
    RentalCategoryRole.income => categoryForIncome,
    RentalCategoryRole.interest => categoryForInterest,
    RentalCategoryRole.maintenance => categoryForMaintenance,
    RentalCategoryRole.management => categoryForManagement,
    RentalCategoryRole.repairs => categoryForRepairs,
    RentalCategoryRole.taxes => categoryForTaxes,
  };

  /// Returns the ids of the category of [role] and of every category below it.
  List<int> categoryTreeIdsOf(RentalCategoryRole role) => _categoryTreeIds[role] ?? const <int>[];

  /// Recomputes the category tree of every role from the current categories.
  void updateCategoryTreeIds() {
    for (final RentalCategoryRole role in RentalCategoryRole.values) {
      _categoryTreeIds[role] = data.getCategoryTreeIds(categoryFieldOf(role).value);
    }
  }

  /// Clears the P&L, its date range and the transaction counters before they are cumulated again.
  void resetTotals() {
    pnlOverYears = <int, RentalPnL>{};
    dateRangeOfOperation.clear();
    fieldTransactionsForIncomes.value = 0;
    fieldTransactionsForExpenses.value = 0;
  }

  /// Builds the field storing the category id of [role] in the role's column.
  static FieldInt<RentBuilding> _categoryFieldFor(RentalCategoryRole role) => FieldInt<RentBuilding>(
    labelKey: role.labelKey,
    serializeName: role.columnName,
    getValueForDisplay: (RentBuilding instance) => instance.getCategoryName(instance.categoryFieldOf(role).value),
    getValueForSerialization: (RentBuilding instance) => instance.categoryFieldOf(role).value,
  );

  /// Returns the field definitions for RentBuilding entities.
  static Fields<RentBuilding> get fields => _fieldDefinitionCache.fields;

  /// Returns the field definitions for RentBuilding column view.
  static Fields<RentBuilding> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  /// Returns the category name for the given category [id].
  String getCategoryName(int id) {
    return data.getCategoryNameFromId(id);
  }

  /// Returns the currency of the associated account or the default currency.
  String getCurrencyOfAssociatedAccount() {
    if (this.account == null) {
      return Constants.defaultCurrency;
    } else {
      return account!.fieldCurrency.value;
    }
  }

  /// Returns lifetime profit-and-loss accumulated across all years.
  RentalPnL getLifeTimePnL() {
    final RentalPnL lifeTimePnL = RentalPnL(date: DateTime.now());
    pnlOverYears.forEach((int _ /* year */, RentalPnL pnl) {
      dateRangeOfOperation.inflate(pnl.date);
      for (final RentalCategoryRole role in RentalCategoryRole.values) {
        lifeTimePnL.add(role, pnl.amountOf(role));
      }
      lifeTimePnL.currency = pnl.currency;
      lifeTimePnL.distributions = pnl.distributions;
    });
    return lifeTimePnL;
  }

  /// Returns true if a transaction category is associated with this rental.
  bool isTransactionAssociatedWithThisRental(int transactionCategoryId) {
    return RentalCategoryRole.values.any(
      (RentalCategoryRole role) => categoryTreeIdsOf(role).contains(transactionCategoryId),
    );
  }

  /// Returns true if a transaction or any split is associated with this rental.
  bool isTransactionOrSplitAssociatedWithThisRental(Transaction t) {
    final int transactionCategoryId = t.fieldCategoryId.value;
    if (t.isSplit) {
      for (final TransactionSplit split in t.splits) {
        if (isTransactionAssociatedWithThisRental(
          split.fieldCategoryId.value,
        )) {
          return true;
        }
      }
      return false;
    } else {
      return isTransactionAssociatedWithThisRental(transactionCategoryId);
    }
  }
}
