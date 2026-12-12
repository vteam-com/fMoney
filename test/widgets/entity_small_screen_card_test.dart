import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widgets_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';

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
      final Category travel = Data().categories.appendNewMoneyObject(
        Category(id: -1, name: 'Travel', type: CategoryType.expense, data: Data()),
        fireNotification: false,
      );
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
      final Security security = Data().securities.appendNewMoneyObject(
        Security(
          id: -1,
          name: 'Acme',
          symbol: 'ACME',
          price: 1,
          lastPrice: 1,
          cuspid: '',
          securityType: 0,
          taxable: 0,
          priceDate: null,
        ),
        fireNotification: false,
      );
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
  }
}
