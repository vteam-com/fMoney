import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/shared/presentation/widgets/transfer_sender_receiver_card.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('the sender and receiver sit side by side when wide, one above the other when narrow', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    final Account savings = createTestAccount('Savings');
    final Transaction sender = createTestTransaction(checking, 'Bank', isTransfer: true);
    final Transaction receiver = createTestTransaction(savings, 'Bank', isTransfer: true);
    final Transfer transfer = Transfer(id: 0, source: sender, relatedTransaction: receiver, isOrphan: false);
    final Finder senderTitle = find.text(AppL10n.tr(AppTranslationKeys.sender));
    final Finder receiverTitle = find.text(AppL10n.tr(AppTranslationKeys.receiver));

    for (final double width in <double>[1100, 400]) {
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: TransferSenderReceiver(transfer: transfer),
          ),
        ),
      );

      expect(tester.takeException(), isNull, reason: 'no overflow at $width');
      final Offset senderAt = tester.getTopLeft(senderTitle);
      final Offset receiverAt = tester.getTopLeft(receiverTitle);
      if (width == 1100) {
        expect(receiverAt.dy, senderAt.dy);
        expect(receiverAt.dx, greaterThan(senderAt.dx));
      } else {
        expect(receiverAt.dy, greaterThan(senderAt.dy));
        expect(receiverAt.dx, senderAt.dx);
      }
    }
  });
}
