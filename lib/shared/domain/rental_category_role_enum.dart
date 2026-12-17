import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/shared_strings_helper.dart';

/// The category roles of a rental building; each role names a category tree and a P&L total.
enum RentalCategoryRole {
  income(
    SharedDomainStrings.domainString030,
    AppTranslationKeys.fieldRentalCategoryForIncome,
    AppTranslationKeys.fieldRevenue,
    SharedDomainStrings.rentalTotalIncome,
  ),
  interest(
    SharedDomainStrings.domainString031,
    AppTranslationKeys.fieldRentalCategoryForInterest,
    AppTranslationKeys.fieldExpenseInterest,
    SharedDomainStrings.rentalTotalInterest,
  ),
  maintenance(
    SharedDomainStrings.domainString032,
    AppTranslationKeys.fieldRentalCategoryForMaintenance,
    AppTranslationKeys.fieldExpenseMaintenance,
    SharedDomainStrings.rentalTotalMaintenance,
  ),
  management(
    SharedDomainStrings.domainString033,
    AppTranslationKeys.fieldRentalCategoryForManagement,
    AppTranslationKeys.fieldExpenseManagement,
    SharedDomainStrings.rentalTotalManagement,
  ),
  repairs(
    SharedDomainStrings.domainString034,
    AppTranslationKeys.fieldRentalCategoryForRepairs,
    AppTranslationKeys.fieldExpenseRepair,
    SharedDomainStrings.rentalTotalRepairs,
  ),
  taxes(
    SharedDomainStrings.domainString035,
    AppTranslationKeys.fieldRentalCategoryForTaxes,
    AppTranslationKeys.fieldExpenseTaxes,
    SharedDomainStrings.rentalTotalTaxes,
  );

  /// Declares a role stored in the RentBuildings column [columnName], shown with the label of [labelKey]; its
  /// lifetime total is the field named [totalFieldName], shown with the label of [totalLabelKey].
  const RentalCategoryRole(this.columnName, this.labelKey, this.totalLabelKey, this.totalFieldName);

  /// Translation key of the label shown for the lifetime total of this role.
  final String totalLabelKey;

  /// Name of the field showing the lifetime total of this role.
  final String totalFieldName;

  /// Name of the RentBuildings column holding the category id of this role.
  final String columnName;

  /// Translation key of the label shown for the column of this role.
  final String labelKey;

  /// True for the roles whose amounts are expenses, that is every role but [income].
  bool get isExpense => this != income;
}
