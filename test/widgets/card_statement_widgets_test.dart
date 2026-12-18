import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/entity_widgets/transaction_widgets_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;
  late Account card;

  setUp(() {
    resetTestData();
    services = createTestServices();
    card = createTestAccount('Visa')..fieldType.value = AccountType.credit;
  });

  tearDown(() => disposeTestServices(services));

  /// Appends a transaction of [amount] on [day] of May 2024 to the card; [isTransfer] marks a card payment.
  Transaction add(int day, double amount, {bool isTransfer = false}) =>
      createTestTransaction(card, 'Shop', isTransfer: isTransfer)
        ..fieldDateTime.value = DateTime(2024, 5, day)
        ..fieldAmount.value.setAmount(amount);

  /// Pumps the Paid On cell of [transaction] and returns the message of its tooltip, or null when it has none.
  Future<String?> paidOnTooltip(WidgetTester tester, Transaction transaction) async {
    await pumpTestApp(
      tester,
      services,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 200,
          child: buildTransactionFieldDisplayWidget(transaction, transaction.fieldPaidOn) ?? const SizedBox(),
        ),
      ),
    );
    final Finder tooltip = find.byType(Tooltip);
    return tooltip.evaluate().isEmpty ? null : tester.widget<Tooltip>(tooltip).message;
  }

  testWidgets('a paid statement sums up what it charged and what paid it, also on its payment', (
    WidgetTester tester,
  ) async {
    add(1, -60);
    final Transaction close = add(2, -40);
    final Transaction payment = add(10, 100, isTransfer: true);
    Data().accounts.onAllDataLoaded();

    const String summary =
        r'Statement from 2024-05-01 to 2024-05-02: charges -$100.00, balance -$100.00. Paid $100.00 on 2024-05-10.';
    expect(await paidOnTooltip(tester, close), summary);
    expect(await paidOnTooltip(tester, payment), summary);
    expect(find.text('↑ 2024-05-02'), findsOneWidget);
  });

  testWidgets('a mismatched statement tells by how much its payment is off', (WidgetTester tester) async {
    final Transaction close = add(1, -100);
    add(10, 90, isTransfer: true);
    Data().accounts.onAllDataLoaded();

    expect(
      await paidOnTooltip(tester, close),
      r'Statement from 2024-05-01 to 2024-05-01: charges -$100.00, balance -$100.00. The payment of $90.00 on '
      r'2024-05-10 is off by -$10.00: transactions are missing or extra.',
    );
  });

  testWidgets('unpaid charges tell since when and what is owed; other rows have no tooltip', (
    WidgetTester tester,
  ) async {
    final Transaction unpaid = add(1, -30);
    final Transaction last = add(3, -20);
    Data().accounts.onAllDataLoaded();

    expect(
      await paidOnTooltip(tester, unpaid),
      r'Not paid since 2024-05-01: charges -$50.00, -$50.00 owed on 2024-05-03.',
    );
    expect(await paidOnTooltip(tester, last), isNull);
  });
}
