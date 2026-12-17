import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/entity_widgets/transaction_widgets_helper.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/widgets/transfer_sender_receiver_card.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  setUp(() {
    // Wires DataAccess.trackMutations and the entity widget providers.
    resetTestData();
  });

  tearDown(() {
    Data().clearExistingData();
    DataFileController.instance = null;
  });

  testWidgets('the payee hint opens the transfer sheet and links the best match', (WidgetTester tester) async {
    final Account checking = createTestAccount('Checking')..isOpen = true;
    final Account savings = createTestAccount('Savings')..isOpen = true;
    final Transaction outgoing = createTestTransaction(checking, null, amount: -42);
    final Transaction incoming = createTestTransaction(savings, null, amount: 42);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Builder(builder: (_) => transactionBuildPayeeOrTransferWidget(outgoing))),
      ),
    );
    await tester.tap(find.byIcon(CupertinoIcons.lightbulb));
    await tester.pumpAndSettle();

    expect(find.text(AppL10n.tr(AppTranslationKeys.matchingTransaction)), findsOneWidget);
    // the same view of a transfer as the Transfers view
    expect(find.byType(TransferSenderReceiver), findsOneWidget);
    expect(find.text(AppL10n.tr(AppTranslationKeys.sender)), findsOneWidget);
    expect(find.text(AppL10n.tr(AppTranslationKeys.receiver)), findsOneWidget);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.recordATransferBetweenTwoAccounts)));
    await tester.pumpAndSettle();

    expect(outgoing.fieldTransfer.value, incoming.uniqueId);
    expect(incoming.fieldTransfer.value, outgoing.uniqueId);
    expect(find.text(AppL10n.tr(AppTranslationKeys.recordATransferBetweenTwoAccounts)), findsNothing);
  });

  testWidgets('the transfer sheet fits a narrow window, the sender above the receiver', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final Account checking = createTestAccount('Checking')..isOpen = true;
    final Account savings = createTestAccount('Savings')..isOpen = true;
    final Transaction outgoing = createTestTransaction(checking, null, amount: -42);
    createTestTransaction(savings, null, amount: 42);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Builder(builder: (_) => transactionBuildPayeeOrTransferWidget(outgoing))),
      ),
    );
    await tester.tap(find.byIcon(CupertinoIcons.lightbulb));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.text(AppL10n.tr(AppTranslationKeys.receiver))).dy,
      greaterThan(tester.getTopLeft(find.text(AppL10n.tr(AppTranslationKeys.sender))).dy),
    );
  });
}
