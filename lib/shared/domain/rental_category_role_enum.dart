import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/shared_strings_helper.dart';

/// The category roles of a rental building; each role names a category tree and a P&L total.
enum RentalCategoryRole {
  income(SharedDomainStrings.domainString030, AppTranslationKeys.fieldRentalCategoryForIncome),
  interest(SharedDomainStrings.domainString031, AppTranslationKeys.fieldRentalCategoryForInterest),
  maintenance(SharedDomainStrings.domainString032, AppTranslationKeys.fieldRentalCategoryForMaintenance),
  management(SharedDomainStrings.domainString033, AppTranslationKeys.fieldRentalCategoryForManagement),
  repairs(SharedDomainStrings.domainString034, AppTranslationKeys.fieldRentalCategoryForRepairs),
  taxes(SharedDomainStrings.domainString035, AppTranslationKeys.fieldRentalCategoryForTaxes);

  /// Declares a role stored in the RentBuildings column [columnName], shown with the label of [labelKey].
  const RentalCategoryRole(this.columnName, this.labelKey);

  /// Name of the RentBuildings column holding the category id of this role.
  final String columnName;

  /// Translation key of the label shown for the column of this role.
  final String labelKey;

  /// True for the roles whose amounts are expenses, that is every role but [income].
  bool get isExpense => this != income;
}
