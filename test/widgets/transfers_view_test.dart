import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/potential_transfer_match_service.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/transfers/transfers_view.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/widgets/pure/center_message_widget.dart';

import '../helpers/money_objects_view_test_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('getList skips a receiver whose sender transaction is missing instead of crashing', (
    WidgetTester tester,
  ) async {
    final Account receiverAccount = createTestAccount('Savings')..isOpen = true;
    final Transaction receiver = createTestTransaction(
      receiverAccount,
      null,
      amount: 200.0,
      date: DateTime(2025, 1, 10),
    );
    receiver.fieldTransfer.value = 987654; // no such transaction

    await pumpTestApp(tester, services, const ViewTransfers());
    expect(tester.listItems<ViewTransfers>(), isEmpty);
  });

  testWidgets('getList returns one transfer for a valid sender/receiver pair', (WidgetTester tester) async {
    final Account senderAccount = createTestAccount('Checking')..isOpen = true;
    final Account receiverAccount = createTestAccount('Savings')..isOpen = true;

    final Transaction sender = createTestTransaction(
      senderAccount,
      null,
      amount: -200.0,
      date: DateTime(2025, 1, 10),
    );
    final Transaction receiver = createTestTransaction(
      receiverAccount,
      null,
      amount: 200.0,
      date: DateTime(2025, 1, 10),
    );
    sender.fieldTransfer.value = receiver.uniqueId;
    receiver.fieldTransfer.value = sender.uniqueId;

    await pumpTestApp(tester, services, const ViewTransfers());
    final List<Transfer> transfers = tester.listItems<ViewTransfers>().cast<Transfer>();

    expect(transfers, hasLength(1));
    expect(transfers.first.isOrphan, isFalse);
    expect(transfers.first.source!.uniqueId, equals(sender.uniqueId));
    expect(transfers.first.relatedTransaction!.uniqueId, equals(receiver.uniqueId));
  });

  testWidgets('closed account transfers come and go as the closed-accounts choice flips while shown', (
    WidgetTester tester,
  ) async {
    final Account senderAccount = createTestAccount('Closed A')..isOpen = false;
    final Account receiverAccount = createTestAccount('Closed B')..isOpen = false;

    final Transaction sender = createTestTransaction(
      senderAccount,
      null,
      amount: -100.0,
      date: DateTime(2025, 1, 11),
    );
    final Transaction receiver = createTestTransaction(
      receiverAccount,
      null,
      amount: 100.0,
      date: DateTime(2025, 1, 11),
    );
    sender.fieldTransfer.value = receiver.uniqueId;
    receiver.fieldTransfer.value = sender.uniqueId;

    services.preferenceController.includeClosedAccounts = false;
    await pumpTestApp(tester, services, const ViewTransfers());
    expect(tester.listItems<ViewTransfers>(), isEmpty);

    services.preferenceController.includeClosedAccounts = true;
    await tester.pumpAndSettle();
    expect(tester.listItems<ViewTransfers>(), hasLength(1));

    services.preferenceController.includeClosedAccounts = false;
    await tester.pumpAndSettle();
    expect(tester.listItems<ViewTransfers>(), isEmpty);
  });

  testWidgets('side panel details returns empty message and transfer details widget for selection', (
    WidgetTester tester,
  ) async {
    final Account senderAccount = createTestAccount('Wallet')..isOpen = true;
    final Account receiverAccount = createTestAccount('Brokerage')..isOpen = true;

    final Transaction sender = createTestTransaction(
      senderAccount,
      null,
      amount: -50.0,
      date: DateTime(2025, 1, 12),
    );
    final Transaction receiver = createTestTransaction(
      receiverAccount,
      null,
      amount: 50.0,
      date: DateTime(2025, 1, 12),
    );
    sender.fieldTransfer.value = receiver.uniqueId;
    receiver.fieldTransfer.value = sender.uniqueId;

    await pumpTestApp(tester, services, const ViewTransfers());
    final List<Transfer> transfers = tester.listItems<ViewTransfers>().cast<Transfer>();

    final SidePanelSupport support = tester.getSidePanelSupport<ViewTransfers>();

    expect(
      support.onDetails!(selectedIds: <int>[]),
      isA<CenterMessage>(),
    );
    expect(
      support.onDetails!(selectedIds: <int>[transfers.first.uniqueId]),
      isNot(isA<CenterMessage>()),
    );
  });

  testWidgets('magic wand scan finds disconnected transfer candidates', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(tester, services, const ViewTransfers());

    final Account fromAccount = createTestAccount('Main Checking')..isOpen = true;
    final Account toAccount = createTestAccount('Credit Card')
      ..isOpen = true
      ..fieldType.value = AccountType.credit;

    createTestTransaction(fromAccount, null, amount: -123.45, date: DateTime(2025, 1, 15));
    createTestTransaction(toAccount, null, amount: 123.45, date: DateTime(2025, 1, 16));

    await tester.tap(
      find.byTooltip(AppL10n.tr(AppTranslationKeys.findMissingTransfers)),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text(AppL10n.tr(AppTranslationKeys.possibleTransferMatches)), findsOneWidget);
    expect(find.text(AppL10n.tr(AppTranslationKeys.recordATransferBetweenTwoAccounts)), findsOneWidget);
  });

  /// Pumps the transfers view, adds a -[sourceAmount] / +[receivedAmount] pair
  /// [daysApart] days apart, then runs the magic wand scan.
  Future<void> scanPair(WidgetTester tester, double sourceAmount, double receivedAmount, int daysApart) async {
    await pumpTestApp(tester, services, const ViewTransfers());
    final Account fromAccount = createTestAccount('Main Checking')..isOpen = true;
    final Account toAccount = createTestAccount('Savings')..isOpen = true;
    createTestTransaction(fromAccount, null, amount: -sourceAmount, date: DateTime(2025, 1, 10));
    createTestTransaction(toAccount, null, amount: receivedAmount, date: DateTime(2025, 1, 10 + daysApart));

    await tester.tap(find.byTooltip(AppL10n.tr(AppTranslationKeys.findMissingTransfers)));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  testWidgets('magic wand scan matches amounts within tolerance across a cent boundary', (
    WidgetTester tester,
  ) async {
    await scanPair(tester, 10.004, 10.006, 1);
    expect(find.text(AppL10n.tr(AppTranslationKeys.recordATransferBetweenTwoAccounts)), findsOneWidget);
  });

  testWidgets('magic wand scan uses the shared day window', (WidgetTester tester) async {
    await scanPair(tester, 50, 50, potentialTransferDefaultMaxDays + 1);
    expect(find.text(AppL10n.tr(AppTranslationKeys.recordATransferBetweenTwoAccounts)), findsNothing);
  });

  testWidgets('recording the last magic wand suggestion links the pair and closes the sheet', (
    WidgetTester tester,
  ) async {
    await scanPair(tester, 75, 75, 0);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.recordATransferBetweenTwoAccounts)));
    await tester.pumpAndSettle();

    expect(Data().transactions.iterableList().where((Transaction t) => t.isTransfer), hasLength(2));
    expect(find.text(AppL10n.tr(AppTranslationKeys.possibleTransferMatches)), findsNothing);
  });

  testWidgets('the magic wand looks into closed accounts only when asked to', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const ViewTransfers());
    final Account checking = createTestAccount('Main Checking')..isOpen = true;
    // An old account emptied into checking before it was closed
    final Account oldSavings = createTestAccount('Old Savings')..isOpen = false;
    createTestTransaction(oldSavings, null, amount: -500, date: DateTime(2020, 3, 1));
    createTestTransaction(checking, null, amount: 500, date: DateTime(2020, 3, 1));
    final Finder suggestion = find.text(AppL10n.tr(AppTranslationKeys.recordATransferBetweenTwoAccounts));
    final Finder includeClosed = find.text(AppL10n.tr(AppTranslationKeys.includeClosedAccountsInFinder));

    await tester.tap(find.byTooltip(AppL10n.tr(AppTranslationKeys.findMissingTransfers)));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(suggestion, findsNothing);

    await tester.tap(includeClosed);
    await tester.pumpAndSettle();
    expect(suggestion, findsOneWidget);

    await tester.tap(includeClosed);
    await tester.pumpAndSettle();
    expect(suggestion, findsNothing);
  });
}
