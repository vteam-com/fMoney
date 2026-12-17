import 'package:money/data/models/data_interface.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// Represents payees.
class Payees extends MoneyObjects<Payee> with NamedMoneyObjects<Payee> {
  /// Creates the collection of the Payees table.
  Payees() : super(tableName: SharedStrings.tablePayees, displayNameKey: AppTranslationKeys.payees);

  @override
  Payee instanceFromJson(MyJson json) => Payee.fromJson(json);

  @override
  String nameOf(Payee item) => item.fieldName.value;

  /// Names a payee id that no payee has, so the dangling reference stays visible.
  @override
  String nameOfMissingId(int id) => '${SharedDomainStrings.domainString162}$id${SharedDomainStrings.domainString163}';

  @override
  void onAllDataLoaded() {
    // Deleted payees too, so a payee merged away shows no stale count.
    for (final Payee payee in iterableList(includeDeleted: true)) {
      payee.fieldCount.value = 0;
      payee.fieldSum.value.setAmount(0);
      payee.categories.clear();
    }

    for (final Transaction t in data.getTransactions()) {
      final Payee? item = get(t.fieldPayee.value);
      if (item != null && t.isForPayee(item.uniqueId)) {
        item.fieldCount.value++;
        item.fieldSum.value += t.fieldAmount.value;
        final String categoryName = data.getCategoryNameFromId(t.fieldCategoryId.value).trim();
        if (categoryName.isNotEmpty) {
          item.categories.add(
            data.getCategoryNameFromId(t.fieldCategoryId.value),
          );
        }
      }
    }
  }

  /// Returns sorted payee names as strings.
  List<String> getSortedPayeeNames() {
    return getListSorted().map((Payee p) => p.fieldName.value).toList();
  }

  /// Attempts to find payee wih the given name
  /// if not found create a new payee and return that instance
  Payee getOrCreate(String name, {bool fireNotification = true}) {
    // getByName finds nothing for an empty name, so look for the blank payee here to create it only once
    Payee? payee = name.isEmpty
        ? iterableList().firstWhereOrNull((Payee item) => item.fieldName.value.isEmpty)
        : getByName(name);

    // if not found add new payee
    if (payee == null) {
      payee = Payee();
      payee.fieldId.value = unsetId;
      payee.fieldName.value = name;
      this.appendNewMoneyObject(
        payee,
        fireNotification: fireNotification,
      );
    }
    return payee;
  }
}
