import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';

import '../helpers/test_fixtures_helper.dart';

/// Builds a buy investment of 10 units at 5.0, not added to the data.
Investment _investment() =>
    Investment(id: 1, security: 1, unitPrice: 5, units: 10, investmentType: InvestmentType.buy.index, tradeType: 0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(resetTestData);

  group('Account fields', () {
    test('edits the account id, currency, description and OFX id', () {
      final Account account = createTestAccount();
      account.fieldAccountId.setValue(account, 'ACC-1');
      account.fieldCurrency.setValue(account, 'CAD');
      account.fieldDescription.setValue(account, 'Daily');
      account.fieldOfxAccountId.setValue(account, 'OFX-9');

      expect(account.fieldAccountId.value, 'ACC-1');
      expect(account.fieldCurrency.value, 'CAD');
      expect(account.fieldDescription.value, 'Daily');
      expect(account.fieldOfxAccountId.value, 'OFX-9');
    });

    test('sorts on the currency text', () {
      final Account usd = createTestAccount('A');
      final Account cad = createTestAccount('B')..fieldCurrency.value = 'CAD';

      expect(usd.fieldCurrency.compare(cad, usd, true), lessThan(0));
      expect(usd.fieldCurrency.compare(usd, cad, true), greaterThan(0));
    });

    test('closes and reopens the account and reports the change', () {
      final Account account = createTestAccount();
      final List<MutationType> mutations = <MutationType>[];
      DataObject.onMutationChanged = ({
        required MutationType mutation,
        required DataObject moneyObject,
        bool recalculateBalances = true,
      }) => mutations.add(mutation);
      addTearDown(() => DataObject.onMutationChanged = null);

      account.fieldIsAccountOpen.setValue(account, false);
      expect(account.isClosed(), isTrue);
      account.fieldIsAccountOpen.setValue(account, true);
      expect(account.isClosed(), isFalse);
      expect(mutations, <MutationType>[MutationType.changed, MutationType.changed]);
    });

    test('shows the newest of the last sync and the last update', () {
      final Account account = createTestAccount();
      account.fieldUpdatedOn.value = DateTime(2024, 1, 1);
      account.fieldLastSync.value = DateTime(2024, 6, 1);
      expect(account.fieldUpdatedOn.getValueForDisplay(account), DateTime(2024, 6, 1));

      account.fieldUpdatedOn.value = DateTime(2024, 9, 1);
      expect(account.fieldUpdatedOn.getValueForDisplay(account), DateTime(2024, 9, 1));
    });
  });

  group('Category fields', () {
    test('edits the budget, color, description, name and type', () {
      final Category category = createTestCategory('Food');
      category.fieldBudget.setValue(category, 120.5);
      category.fieldColor.setValue(category, '#ff0000');
      category.fieldDescription.setValue(category, 'Groceries');
      category.fieldName.setValue(category, 'Food & Drinks');
      category.fieldType.setValue(category, CategoryType.income.index);

      expect(category.fieldBudget.value.asDouble(), 120.5);
      expect(category.fieldColor.value, '#ff0000');
      expect(category.fieldDescription.value, 'Groceries');
      expect(category.fieldName.value, 'Food & Drinks');
      expect(category.fieldType.value, CategoryType.income);
    });

    test('sorts on the name and on the brightness of the color', () {
      final Category dark = createTestCategory('Bills')..fieldColor.value = '#000000';
      final Category light = createTestCategory('Zoo')..fieldColor.value = '#ffffff';

      expect(dark.fieldName.compare(dark, light, true), lessThan(0));
      expect(dark.fieldColor.compare(dark, light, true), lessThan(0));
      expect(dark.fieldColor.compare(light, dark, true), greaterThan(0));
    });
  });

  group('Security fields', () {
    test('edits the prices, price date, name and symbol', () {
      final Security security = createTestSecurity('ABC');
      security.fieldLastPrice.setValue(security, 12.25);
      security.fieldPrice.setValue(security, 13.5);
      security.fieldPriceDate.setValue(security, DateTime(2024, 3, 15));
      security.fieldName.setValue(security, 'Abc Corp');
      security.fieldSymbol.setValue(security, 'ABCX');

      expect(security.fieldLastPrice.value.asDouble(), 12.25);
      expect(security.fieldPrice.value.asDouble(), 13.5);
      expect(security.fieldPriceDate.value, DateTime(2024, 3, 15));
      expect(security.fieldName.value, 'Abc Corp');
      expect(security.fieldSymbol.value, 'ABCX');

      security.fieldPriceDate.setValue(security, 42);
      expect(security.fieldPriceDate.value, isNull);
    });
  });

  group('Transaction fields', () {
    test('edits the memo, shows the status letter and sorts on the sales tax', () {
      final Account account = createTestAccount();
      final Transaction low = createTestTransaction(account, 'Shop');
      final Transaction high = createTestTransaction(account, 'Shop');
      low.fieldSalesTax.value.setAmount(1);
      high.fieldSalesTax.value.setAmount(2);

      low.fieldMemo.setValue(low, 'Receipt kept');
      expect(low.fieldMemo.value, 'Receipt kept');

      low.fieldStatus.value = TransactionStatus.none;
      expect(low.fieldStatus.getValueForDisplay(low), '');
      low.fieldStatus.value = TransactionStatus.cleared;
      expect(low.fieldStatus.getValueForDisplay(low), isNotEmpty);

      expect(low.fieldSalesTax.compare(low, high, true), lessThan(0));
      expect(low.fieldSalesTax.compare(high, low, true), greaterThan(0));
    });

    test('paints the right stripe only for a paired row', () {
      final Transaction transaction = createTestTransaction(createTestAccount(), 'Card');
      expect(transaction.getRightAdornmentColor(), const Color(0x00000000));
      expect(transaction.getShowRightAdornmentTopCap(), isFalse);
      expect(transaction.getShowRightAdornmentBottomCap(), isFalse);

      transaction
        ..pairHighlightColor = Colors.orange
        ..pairHighlightTopCap = true
        ..pairHighlightBottomCap = true;
      expect(transaction.getRightAdornmentColor(), Colors.orange);
      expect(transaction.getShowRightAdornmentTopCap(), isTrue);
      expect(transaction.getShowRightAdornmentBottomCap(), isTrue);
    });
  });

  group('Investment fields', () {
    test('edits the activity, trade type, unit price and units', () {
      final Investment investment = _investment();
      investment.fieldInvestmentType.setValue(investment, InvestmentType.sell.index);
      investment.fieldTradeType.setValue(investment, 2);
      investment.fieldUnitPrice.setValue(investment, 7.5);
      investment.fieldUnits.setValue(investment, '3');

      expect(investment.fieldInvestmentType.value, InvestmentType.sell.index);
      expect(investment.fieldTradeType.value, 2);
      expect(investment.fieldUnitPrice.value.asDouble(), 7.5);
      expect(investment.fieldUnits.value, 3);
      // the activity edit stashes the values from before it, to tell what changed
      expect(investment.valueBeforeEdit, isNotNull);
    });

    test('maps an unknown activity value to none', () {
      final Investment investment = _investment();
      investment.fieldInvestmentType.setValue(investment, 99);
      expect(investment.fieldInvestmentType.value, InvestmentType.none.index);
    });
  });

  group('TransactionSplit fields', () {
    test('edits the amount and category, and reads the category by name', () {
      final Category food = createTestCategory('Food');
      final TransactionSplit split = TransactionSplit(
        id: 0,
        transactionId: 1,
        categoryId: -1,
        payeeId: -1,
        amount: 0,
        transferId: -1,
        memo: '',
        flags: 0,
        budgetBalanceDate: null,
        data: Data(),
      );

      split.fieldAmount.setValue(split, -25.75);
      split.fieldCategoryId.setValue(split, food.uniqueId);

      expect(split.fieldAmount.value.asDouble(), -25.75);
      expect(split.fieldCategoryId.value, food.uniqueId);
      expect(split.fieldCategoryId.getReadableValue(split), 'Food');
    });
  });
}
