import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/alias_type_helper.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/alias_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/loan_payment_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widgets_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/list/list_item_card.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

import '../helpers/test_fixtures_helper.dart';

/// Width of a phone in portrait, where lists show one card per row.
const double _narrowWidth = 320;

/// Width of a wide panel, for the same cards.
const double _wideWidth = 900;

/// Pumps the small-screen card of [instance] in a box [width] wide to check its layout.
Future<void> _pumpCard(WidgetTester tester, AppServices services, DataObject instance, double width) async {
  await pumpTestApp(
    tester,
    services,
    Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: width, child: buildEntitySmallScreenWidget(instance)),
    ),
  );
}

void main() {
  late AppServices services;
  late Account checking;
  late Account savings;

  setUp(() {
    resetTestData();
    services = createTestServices();
    checking = createTestAccount('Everyday Checking Account With A Long Name');
    savings = createTestAccount('Savings');
  });

  tearDown(() => disposeTestServices(services));

  /// Returns the transfer sent from checking to savings.
  Transaction createTransfer() {
    final Transaction source = Transaction(date: DateTime(2024, 3, 15));
    source.fieldAccountId.value = checking.uniqueId;
    source.fieldAmount.value.setAmount(-250);
    source.fieldMemo.value = 'Rainy day fund';
    source.fieldTransfer.value = -1;
    source.fieldTransferSplit.value = -1;
    Data().appendNewTransaction(source, fireNotification: false);
    Data().makeTransferLinkage(transactionSource: source, destinationAccount: savings);
    return source;
  }

  for (final double width in <double>[_narrowWidth, _wideWidth]) {
    testWidgets('a transfer card names both accounts, its memo, amount and date at width $width', (
      WidgetTester tester,
    ) async {
      final Transaction source = createTransfer();

      await _pumpCard(tester, services, source.instanceOfTransfer!, width);

      expect(tester.takeException(), isNull);
      expect(find.text(AppL10n.tr(AppTranslationKeys.smallScreenContentGoesHere)), findsNothing);
      expect(find.text(checking.fieldName.value), findsOneWidget);
      expect(find.textContaining('→ Savings'), findsOneWidget);
      expect(find.textContaining('Rainy day fund'), findsOneWidget);
      expect(find.text('2024-03-15'), findsOneWidget);
    });

    testWidgets('an event card shows its name, category, duration and start date at width $width', (
      WidgetTester tester,
    ) async {
      final Category travel = createTestCategory('Travel');
      final Event event = Data().events.appendNewMoneyObject(
        Event(
          id: -1,
          name: 'Trip',
          categoryId: travel.uniqueId,
          dateBegin: DateTime(2024, 6, 1),
          dateEnd: DateTime(2024, 6, 10),
          people: '',
          memo: 'Summer',
          data: Data(),
        ),
        fireNotification: false,
      );

      await _pumpCard(tester, services, event, width);

      expect(tester.takeException(), isNull);
      expect(find.text('Trip'), findsOneWidget);
      expect(find.textContaining('Travel'), findsOneWidget);
      expect(find.textContaining('Summer'), findsOneWidget);
      expect(find.text(event.durationAsString), findsOneWidget);
      expect(find.text('2024-06-01'), findsOneWidget);
    });

    testWidgets('an investment card shows its symbol, account and date at width $width', (
      WidgetTester tester,
    ) async {
      final Security security = createTestSecurity('ACME');
      final Transaction purchase = createTestTransaction(checking, 'Broker');
      final Investment investment = Investment(
        id: purchase.uniqueId,
        security: security.uniqueId,
        unitPrice: 10,
        units: 5,
        investmentType: 0,
        tradeType: 0,
        data: Data(),
      );
      Data().investments.appendMoneyObject(investment);

      await _pumpCard(tester, services, investment, width);

      expect(tester.takeException(), isNull);
      expect(find.text('ACME'), findsOneWidget);
      expect(find.textContaining(checking.fieldName.value), findsOneWidget);
      expect(find.text('2024-05-01'), findsOneWidget);
    });

    testWidgets('a transaction card joins category and memo, and date and account, on one line each at width $width', (
      WidgetTester tester,
    ) async {
      final Category food = createTestCategory('Food');
      final Transaction withMemo = createTestTransaction(savings, 'Grocer', category: food)..fieldMemo.value = 'Lunch';
      final Transaction withoutMemo = createTestTransaction(savings, 'Grocer', category: food);

      await _pumpCard(tester, services, withMemo, width);
      expect(tester.takeException(), isNull);
      expect(find.text(joinCardDetails(<String>['Food', 'Lunch'])), findsOneWidget);
      expect(find.text(joinCardDetails(<String>[withMemo.dateTimeAsString, 'Savings'])), findsOneWidget);

      await _pumpCard(tester, services, withoutMemo, width);
      expect(find.text('Food'), findsOneWidget, reason: 'no separator or empty line without a memo');
    });

    testWidgets('an alias card shows its type alone at width $width', (WidgetTester tester) async {
      final Alias alias = Alias(
        id: -1,
        pattern: 'ATT*',
        flags: 0,
        payeeId: Data().payees.getOrCreate('AT&T', fireNotification: false).uniqueId,
        data: Data(),
      );

      await _pumpCard(tester, services, alias, width);
      expect(tester.takeException(), isNull);
      expect(find.text(getAliasTypeAsString(alias.type)), findsOneWidget);
    });

    testWidgets('a loan payment card shows the principal in color in the account currency at width $width', (
      WidgetTester tester,
    ) async {
      final Account loan = createTestAccount('Car loan')..fieldCurrency.value = 'EUR';
      final LoanPayment payment = LoanPayment(
        id: -1,
        accountId: loan.uniqueId,
        date: DateTime(2024),
        memo: '',
        principal: 100,
        interest: 5,
        data: Data(),
      );

      await _pumpCard(tester, services, payment, width);
      expect(tester.takeException(), isNull);
      final WidgetFromData principal = tester.widget<WidgetFromData>(find.byType(WidgetFromData));
      expect(principal.amountModel.asDouble(), 100);
      expect(principal.amountModel.iso4217, 'EUR');
      expect(find.text(getAmountAsStringUsingCurrency(5, iso4217code: 'EUR')), findsOneWidget);
    });
  }
}
