import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/currency_entity.dart';
import 'package:money/shared/domain/online_account_entity.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/rental_category_role_enum.dart';
import 'package:money/shared/domain/rental_unit_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/transaction_extra_entity.dart';

/// Numeric columns with a custom serializer but no custom display value must
/// persist the instance value, not the field default.
void main() {
  test('Account persists OnlineAccount and ReconcileWarning', () {
    final Account account = Account()
      ..fieldOnlineAccount.value = 5
      ..fieldReconcileWarning.value = 7;
    final MyJson json = account.getPersistableJSon();
    expect(json['OnlineAccount'], 5);
    expect(json['ReconcileWarning'], 7);
  });

  test('Category persists Frequency and TaxRefNum', () {
    final Category category = Category(id: 1, name: 'c', type: CategoryType.expense)
      ..fieldFrequency.value = 3
      ..fieldTaxRefNum.value = 9;
    final MyJson json = category.getPersistableJSon();
    expect(json['Frequency'], 3);
    expect(json['TaxRefNum'], 9);
  });

  test('RentUnit persists Building', () {
    final RentUnit unit = RentUnit()..fieldBuilding.value = 4;
    expect(unit.getPersistableJSon()['Building'], 4);
  });

  test('TransactionExtra persists Transaction and TaxYear', () {
    final TransactionExtra extra = TransactionExtra(id: 1, transaction: 11, taxYear: 2024, taxDate: null);
    final MyJson json = extra.getPersistableJSon();
    expect(json['Transaction'], 11);
    expect(json['TaxYear'], 2024);
  });

  group('fromJson', () {
    test('reads back every column an entity writes', () {
      final Account account = Account()
        ..fieldId.value = 3
        ..fieldName.value = 'Checking'
        ..fieldType.value = AccountType.credit
        ..fieldCurrency.value = 'EUR'
        ..fieldOnlineAccount.value = 2
        ..fieldCategoryIdForInterest.value = 8
        ..fieldLastSync.value = DateTime(2024, 5, 6);
      account.fieldOpeningBalance.value.setAmount(12.5);
      final Security security = Security.fromJson(<String, dynamic>{'Id': 4, 'Symbol': 'MSFT', 'Price': 1.25});
      final Currency currency = Currency.fromJson(<String, dynamic>{'Id': 5, 'Symbol': 'CAD', 'Ratio': 0.75});

      expect(Account.fromJson(account.getPersistableJSon()).getPersistableJSon(), account.getPersistableJSon());
      expect(Security.fromJson(security.getPersistableJSon()).getPersistableJSon(), security.getPersistableJSon());
      expect(Currency.fromJson(currency.getPersistableJSon()).getPersistableJSon(), currency.getPersistableJSon());
      expect(security.fieldPrice.value.asDouble(), 1.25);
      expect(currency.fieldRatio.value, 0.75);
    });

    test('gives missing columns the defaults of each field', () {
      final Account account = Account.fromJson(<String, dynamic>{});
      expect(account.uniqueId, unsetId);
      expect(account.fieldCurrency.value, Constants.defaultCurrency);
      expect(account.fieldType.value, AccountType.values.first, reason: 'a missing type reads as 0');
      expect(account.fieldOnlineAccount.value, 0);
      expect(account.fieldCategoryIdForInterest.value, unsetId);
      expect(account.fieldCategoryIdForPrincipal.value, unsetId);
      expect(account.fieldLastSync.value, isNull);

      final RentBuilding building = RentBuilding.fromJson(<String, dynamic>{});
      expect(building.fieldPurchasedDate.value, isNotNull, reason: 'a building without a purchase date gets today');
      expect(building.categoryFieldOf(RentalCategoryRole.income).value, unsetId);

      expect(Category.fromJson(<String, dynamic>{}).fieldParentId.value, unsetId);
      expect(RentUnit.fromJson(<String, dynamic>{}).fieldBuilding.value, unsetId);
      expect(TransactionExtra.fromJson(<String, dynamic>{}).fieldTransaction.value, unsetId);
    });

    test('applies the reading rules of special columns', () {
      final Category category = Category.fromJson(<String, dynamic>{'Id': 2, 'Color': ' #FF0000 ', 'Type': 2});
      expect(category.fieldColor.value, '#FF0000');
      expect(category.fieldType.value, CategoryTypeExtension.fromInt(2));

      final OnlineAccount online = OnlineAccount.fromJson(<String, dynamic>{'Name': 'Bank', 'FID': 1234});
      expect(online.fieldName.value, 'Bank');
      expect(
        online.passThroughFields.firstWhere((FieldString<OnlineAccount> f) => f.serializeName == 'FID').value,
        '1234',
      );

      final Payee payee = Payee.fromJson(<String, dynamic>{'Id': 7, 'Name': 'Shop'});
      expect(payee.uniqueId, 7);
      expect(payee.fieldName.value, 'Shop');
    });

    test('describes itself with the columns it writes', () {
      final RentUnit unit = RentUnit.fromJson(<String, dynamic>{'Id': 1, 'Name': 'A', 'Building': 2});
      expect(unit.toString(), 'Id:1|Building:2|Name:A|Renter:|Note:');
    });
  });
}
