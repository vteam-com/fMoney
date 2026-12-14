import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/investment_import_fields_helper.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/investment/investment_import_panel.dart';
import 'package:money/views/imports/investment/investment_import_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// The text fields of the investment form, in the order the form shows them.
enum _Field { account, date, investmentType, category, symbol, units, amountPerUnit, transactionAmount, description }

void main() {
  late AppServices services;
  late Account brokerage;

  setUp(() async {
    resetTestData();
    services = createTestServices();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await services.preferenceController.init();
    brokerage = createTestAccount('Brokerage');
  });

  tearDown(() => disposeTestServices(services));

  /// Opens the investment form for [brokerage], starting as a purchase of one unit.
  Future<void> openForm(WidgetTester tester) async {
    await pumpTestApp(tester, services, const SizedBox());
    showImportInvestment(
      data: Data(),
      inputData: InvestmentImportFields(
        account: brokerage,
        date: DateTime(2024, 1, 15),
        investmentType: InvestmentType.buy,
        category: Data().categories.investmentOther,
        symbol: '',
        units: 1,
        amountPerUnit: 0,
        transactionAmount: 0,
        description: '',
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Types [text] in the form's [field].
  Future<void> type(WidgetTester tester, _Field field, String text) async {
    final Finder fields = find.descendant(
      of: find.byType(ImportInvestmentPanel),
      matching: find.byType(CupertinoTextField),
    );
    expect(fields, findsNWidgets(_Field.values.length));
    await tester.enterText(fields.at(field.index), text);
    await tester.pump();
  }

  /// Presses the form's Add investment button.
  Future<void> addInvestment(WidgetTester tester) async {
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.addInvestment)));
    await tester.pumpAndSettle();
  }

  testWidgets('records the investment and its transaction as typed in the form', (WidgetTester tester) async {
    final Category fees = createTestCategory('Brokerage fees');
    await openForm(tester);

    await type(tester, _Field.date, '2024-02-20');
    await type(tester, _Field.investmentType, getInvestmentTypeText(InvestmentType.sell));
    await type(tester, _Field.category, 'Brokerage fees');
    await type(tester, _Field.symbol, 'ACME');
    await type(tester, _Field.units, '3');
    await type(tester, _Field.amountPerUnit, '10');
    await type(tester, _Field.transactionAmount, '30');
    await type(tester, _Field.description, 'Sold ACME');
    await addInvestment(tester);

    expect(find.byType(ImportInvestmentPanel), findsNothing, reason: 'the form closes once the investment is added');
    final Transaction transaction = Data().transactions.iterableList().single;
    expect(transaction.fieldAccountId.value, brokerage.uniqueId);
    expect(transaction.fieldDateTime.value, DateTime(2024, 2, 20));
    expect(transaction.fieldCategoryId.value, fees.uniqueId);
    expect(transaction.fieldMemo.value, 'Sold ACME');
    expect(transaction.fieldAmount.value.asDouble(), 30);

    final Investment investment = Data().investments.iterableList().single;
    expect(investment.uniqueId, transaction.uniqueId);
    expect(investment.fieldUnits.value, 3);
    expect(investment.fieldUnitPrice.value.asDouble(), 10);
    expect(investment.fieldInvestmentType.value, InvestmentType.sell.index);
    expect(Data().securities.getBySymbol('ACME'), isNotNull);
  });

  testWidgets('refuses a number it cannot read and keeps the form open', (WidgetTester tester) async {
    await openForm(tester);

    await type(tester, _Field.units, 'three');
    await addInvestment(tester);

    expect(find.text(AppL10n.tr(AppTranslationKeys.importInvalidNumberEntered)), findsOneWidget);
    expect(find.byType(ImportInvestmentPanel), findsOneWidget);
    expect(Data().transactions.iterableList(), isEmpty);
    expect(Data().investments.iterableList(), isEmpty);
    await dismissSnackBars(tester);
  });
}
