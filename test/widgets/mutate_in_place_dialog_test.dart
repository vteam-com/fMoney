import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/presentation/dialogs/delete_money_objects_dialog.dart';
import 'package:money/shared/presentation/dialogs/mutate_split_dialog.dart';
import 'package:money/shared/presentation/dialogs/mutate_transaction_dialog.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/dialogs/dialog_full_screen.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;
  late Transaction transaction;

  setUp(() {
    resetTestData();
    services = createTestServices();
    transaction = createTestTransaction(createTestAccount(), 'Grocer');
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps an empty page and returns a context that can show dialogs.
  Future<BuildContext> pumpPage(WidgetTester tester) async {
    await pumpTestApp(tester, services, const SizedBox());
    return tester.element(find.byType(SizedBox));
  }

  /// Appends a split of [transaction] whose memo is [memo].
  TransactionSplit createSplit(String memo) {
    final TransactionSplit split = TransactionSplit(
      id: -1,
      transactionId: transaction.uniqueId,
      categoryId: -1,
      payeeId: -1,
      amount: 10,
      transferId: -1,
      memo: memo,
      flags: 0,
      budgetBalanceDate: null,
      data: Data(),
    );
    return Data().splits.appendNewMoneyObject(split, fireNotification: false);
  }

  testWidgets('a click outside keeps the split dialog open; Escape mid-edit rolls the split back', (
    WidgetTester tester,
  ) async {
    final TransactionSplit split = createSplit('before');
    final BuildContext context = await pumpPage(tester);
    showSplitAndActions(context: context, split: split);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Constants.keyButtonEdit));
    await tester.pumpAndSettle();
    split.fieldMemo.value = 'after';
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byKey(Constants.keyButtonApplyOrDone), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byKey(Constants.keyButtonApplyOrDone), findsNothing);
    expect(split.fieldMemo.value, 'before');
  });

  testWidgets('deleting from the split dialog confirms with the split name and closes both dialogs', (
    WidgetTester tester,
  ) async {
    final TransactionSplit split = createSplit('memo');
    final BuildContext context = await pumpPage(tester);
    showSplitAndActions(context: context, split: split);
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.delete)));
    await tester.pumpAndSettle();
    final String splitName = AppL10n.tr(AppTranslationKeys.split);
    expect(find.text('${AppL10n.tr(AppTranslationKeys.delete)} $splitName'), findsOneWidget);
    expect(
      find.text(AppL10n.tr(AppTranslationKeys.deleteThisItemQuestion, params: <String, String>{'item': splitName})),
      findsOneWidget,
    );

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.delete)).last);
    await tester.pumpAndSettle();

    expect(split.isDeleted, isTrue);
    expect(find.byKey(Constants.keyButtonEdit), findsNothing);
  });

  testWidgets('duplicating a transaction adds the copy and edits it, offering Done until it changes', (
    WidgetTester tester,
  ) async {
    final BuildContext context = await pumpPage(tester);
    showTransactionAndActions(context: context, transaction: transaction);
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.duplicate)));
    await tester.pumpAndSettle();

    expect(Data().transactions.iterableList().length, 2);
    expect(
      find.descendant(
        of: find.byKey(Constants.keyButtonApplyOrDone),
        matching: find.text(AppL10n.tr(AppTranslationKeys.done)),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(Constants.keyButtonApplyOrDone));
    await tester.pumpAndSettle();
    expect(find.byKey(Constants.keyButtonApplyOrDone), findsNothing);
  });

  testWidgets('the delete confirmation says so when nothing is selected or the items are still in use', (
    WidgetTester tester,
  ) async {
    final BuildContext context = await pumpPage(tester);
    final Payee grocer = Data().payees.getByName('Grocer')!;

    confirmAndDeleteMoneyObjects(
      context: context,
      moneyObjects: <DataObject>[],
      nameSingular: 'payee',
      namePlural: 'payees',
    );
    await tester.pumpAndSettle();
    expect(find.text(AppL10n.tr(AppTranslationKeys.noItemsToDelete)), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    confirmAndDeleteMoneyObjects(
      context: context,
      moneyObjects: <DataObject>[grocer],
      nameSingular: 'payee',
      namePlural: 'payees',
    );
    await tester.pump();
    expect(
      find.text(AppL10n.tr(AppTranslationKeys.deleteBlockedByReferences, params: <String, String>{'count': '1'})),
      findsOneWidget,
    );
    expect(grocer.isDeleted, isFalse);
    await dismissSnackBars(tester);
  });

  testWidgets('the delete confirmation of one item lists its fields on a phone and on a desktop', (
    WidgetTester tester,
  ) async {
    for (final Size window in <Size>[const Size(360, 700), testWindowSize]) {
      final BuildContext context = await pumpPage(tester);
      tester.view.physicalSize = window;
      await tester.pumpAndSettle();

      confirmAndDeleteMoneyObjects(
        context: context,
        moneyObjects: <DataObject>[transaction],
        nameSingular: 'transaction',
        namePlural: 'transactions',
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'no overflow in a ${window.width} wide window');
      expect(find.text(transaction.fieldMemo.label), findsOneWidget);
      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
      await tester.pumpAndSettle();
      expect(transaction.isDeleted, isFalse);
    }
  });

  testWidgets('editing puts each settable field\'s editor under its caption, on a phone and on a desktop', (
    WidgetTester tester,
  ) async {
    /// Finds the editable text input that a screen reader names [label]; read-only values are selectable text.
    Finder inputLabelled(String label) => find.descendant(
      of: find.byWidgetPredicate((Widget widget) => widget is Semantics && widget.properties.label == label),
      matching: find.byWidgetPredicate((Widget widget) => widget is EditableText && !widget.readOnly),
    );

    for (final Size window in <Size>[const Size(360, 800), testWindowSize]) {
      final BuildContext context = await pumpPage(tester);
      tester.view.physicalSize = window;
      await tester.pumpAndSettle();
      showTransactionAndActions(context: context, transaction: transaction);
      await tester.pumpAndSettle();
      expect(inputLabelled(transaction.fieldMemo.label), findsNothing, reason: 'read-only until Edit');

      await tester.tap(find.byKey(Constants.keyButtonEdit));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'no overflow in a ${window.width} wide window');
      await tester.enterText(inputLabelled(transaction.fieldMemo.label), 'Weekly groceries');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(transaction.fieldMemo.value, 'Weekly groceries');
      expect(
        find.descendant(
          of: find.byKey(Constants.keyButtonApplyOrDone),
          matching: find.text(AppL10n.tr(AppTranslationKeys.apply)),
        ),
        findsOneWidget,
      );
      // The account is not edited here: it shows its name, not an input.
      expect(inputLabelled(transaction.fieldAccountId.label), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(transaction.fieldMemo.value, isNot('Weekly groceries'), reason: 'closing without Apply rolls back');
    }
  });

  group('the transaction dialog', () {
    /// Opens the dialog of [transaction] in a window [size] wide and tall, then starts editing.
    Future<void> openAndEdit(WidgetTester tester, Size size) async {
      final BuildContext context = await pumpPage(tester);
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      showTransactionAndActions(context: context, transaction: transaction);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Constants.keyButtonEdit));
      await tester.pumpAndSettle();
    }

    testWidgets('fills a phone-wide window', (WidgetTester tester) async {
      await openAndEdit(tester, const Size(360, 700));

      expect(find.byType(FullScreenDialog), findsOneWidget);
      expect(find.byKey(Constants.keyButtonApplyOrDone), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('floats over a wide window', (WidgetTester tester) async {
      await openAndEdit(tester, const Size(1200, 800));

      expect(find.byType(FullScreenDialog), findsNothing);
      expect(find.byType(MyAlertDialog), findsOneWidget);
      expect(find.byKey(Constants.keyButtonApplyOrDone), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
