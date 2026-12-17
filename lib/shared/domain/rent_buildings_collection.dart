import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/rental_unit_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// Represents rent buildings.
class RentBuildings extends MoneyObjects<RentBuilding> {
  /// Creates the collection of the RentBuildings table.
  RentBuildings()
    : super(tableName: SharedStrings.tableRentBuildings, displayNameKey: AppTranslationKeys.collectionRentBuildings);

  @override
  RentBuilding instanceFromJson(MyJson json) {
    return RentBuilding.fromJson(json, data);
  }

  @override
  void onAllDataLoaded() {
    for (final RentBuilding rental in iterableList(includeDeleted: true)) {
      rental.updateCategoryTreeIds();
      rental.associateAccountToBuilding();
      cumulateTransactions(rental);
      rental.units = data.getRentUnits().where((RentUnit unit) => unit.fieldBuilding.value == rental.uniqueId).toList();
    }
  }

  /// Accumulates transaction data for a given rental building.
  ///
  /// Iterates through all transactions and uses the `cumulatePnL` method
  /// of the provided `rental` object to aggregate profit and loss data.
  void cumulateTransactions(RentBuilding rental) {
    // Reset the accumulated P&L data for the rental.
    rental.resetTotals();

    // Iterate through all transactions in the data store.
    for (Transaction t in data.getTransactions()) {
      // Accumulate P&L for the rental based on the current transaction.
      rental.cumulatePnL(t);
    }
    rental.lifeTimePnL = rental.getLifeTimePnL();
  }
}
