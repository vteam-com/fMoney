import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/alias_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/dialogs/mutate_money_object_dialog.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/transactions/transaction_actions_helper.dart';
import 'package:money/views/home/transactions/transactions_view.dart';
import 'package:money/views/panels/dialogs/similar_payees_dialog.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

import '../helpers/money_objects_view_test_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;
  late Account checking;

  setUp(() {
    resetTestData();
    services = createTestServices();
    checking = createTestAccount();
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps the transactions view.
  Future<void> pumpTransactions(WidgetTester tester) async {
    await pumpTestApp(tester, services, const ViewTransactions());
  }

  testWidgets('right-click selects the row and offers every action with its shortcut', (WidgetTester tester) async {
    final Transaction t = createTestTransaction(checking, 'Grocer');
    await pumpTransactions(tester);

    await tester.tap(find.text('Grocer').first, buttons: kSecondaryButton);
    await tester.pumpAndSettle();

    expect(tester.selectedIds<ViewTransactions>(), <int>[t.uniqueId]);
    for (final TransactionAction action in transactionActions) {
      expect(find.text(action.label), findsOneWidget);
    }
    expect(find.text('Ctrl+Shift+C'), findsOneWidget);
  });

  testWidgets('change category applies the picked suggestion to every selected transaction', (
    WidgetTester tester,
  ) async {
    final Category food = Data().categories.addNewCategory(name: 'Food');
    createTestTransaction(checking, 'Grocer', category: food);
    final Transaction first = createTestTransaction(checking, 'Grocer');
    final Transaction second = createTestTransaction(checking, 'Grocer');
    await pumpTransactions(tester);
    final TransactionAction changeCategory = transactionActions.firstWhere(
      (TransactionAction action) => action.label == AppL10n.tr(AppTranslationKeys.changeCategory),
    );

    changeCategory.run(tester.element(find.byType(ViewTransactions)), <Transaction>[first, second]);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Food'));
    await tester.pump();
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
    await tester.pumpAndSettle();

    expect(first.fieldCategoryId.value, food.uniqueId);
    expect(second.fieldCategoryId.value, food.uniqueId);
  });

  testWidgets('a keyboard shortcut opens the action on the selection', (WidgetTester tester) async {
    final Transaction t = createTestTransaction(checking, 'Grocer');
    await pumpTransactions(tester);
    await tester.tap(find.text('Grocer').first);
    await tester.pumpAndSettle();
    expect(tester.selectedIds<ViewTransactions>(), <int>[t.uniqueId]);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('key_pick_payee')), findsOneWidget);
  });

  testWidgets('create alias keeps the alias on apply and discards it on cancel', (WidgetTester tester) async {
    final Transaction t = createTestTransaction(checking, 'ATT*BILL');
    await pumpTransactions(tester);

    /// Opens the alias action from the row's context menu.
    Future<void> openCreateAlias() async {
      await tester.tap(find.text('ATT*BILL').first, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.createAlias)));
      await tester.pumpAndSettle();
    }

    await openCreateAlias();
    expect(find.byKey(const Key('key_pick_alias_payee')), findsOneWidget);
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
    await tester.pumpAndSettle();
    expect(Data().aliases.iterableList(), isEmpty, reason: 'cancel discards the new alias');
    expect(Data().aliases.length, 0, reason: 'nor keeps it as a pending deletion');

    await openCreateAlias();
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
    await tester.pumpAndSettle();
    final Alias alias = Data().aliases.iterableList().single;
    expect(alias.fieldPattern.value, 'ATT*BILL');
    expect(alias.fieldPayeeId.value, t.fieldPayee.value);
  });

  testWidgets('create alias skips transfers, and offers nothing when only transfers are selected', (
    WidgetTester tester,
  ) async {
    final Transaction transfer = createTestTransaction(checking, 'Savings', isTransfer: true);
    final Transaction grocer = createTestTransaction(checking, 'Grocer');
    await pumpTransactions(tester);
    final TransactionAction createAlias = transactionActions.firstWhere(
      (TransactionAction action) => action.label == AppL10n.tr(AppTranslationKeys.createAlias),
    );

    createAlias.run(tester.element(find.byType(ViewTransactions)), <Transaction>[transfer]);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('key_pick_alias_payee')), findsNothing);
    expect(Data().aliases.iterableList(), isEmpty, reason: 'a transfer alone gives nothing to alias');

    createAlias.run(tester.element(find.byType(ViewTransactions)), <Transaction>[transfer, grocer]);
    await tester.pumpAndSettle();
    final Alias alias = Data().aliases.iterableList().single;
    expect(alias.fieldPattern.value, 'Grocer', reason: "the transfer's text is left out of the pattern");
    expect(alias.fieldPayeeId.value, grocer.fieldPayee.value, reason: 'the payee comes from the non-transfer');
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
    await tester.pumpAndSettle();
  });

  /// Right-clicks the first row showing [text], then picks the action captioned by the translation of [labelKey].
  Future<void> runFromMenu(WidgetTester tester, String text, String labelKey) async {
    await tester.tap(find.text(text).first, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppL10n.tr(labelKey)));
    await tester.pumpAndSettle();
  }

  /// Types [text] into the picker with [key].
  Future<void> typeInPicker(WidgetTester tester, Key key, String text) async {
    await tester.enterText(find.descendant(of: find.byKey(key), matching: find.byType(EditableText)), text);
    await tester.pump();
  }

  testWidgets('on macOS the menu shows the shortcuts with the Command and Shift symbols', (WidgetTester tester) async {
    createTestTransaction(checking, 'Grocer');
    await pumpTransactions(tester);

    await tester.tap(find.text('Grocer').first, buttons: kSecondaryButton);
    await tester.pumpAndSettle();

    expect(find.text('⇧⌘C'), findsOneWidget);
    expect(find.text('⌘E'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('Edit opens the edit dialog on the selection', (WidgetTester tester) async {
    createTestTransaction(checking, 'Grocer');
    await pumpTransactions(tester);

    await runFromMenu(tester, 'Grocer', AppTranslationKeys.edit);

    expect(find.byType(DialogMutateMoneyObject), findsOneWidget);
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
    await tester.pumpAndSettle();
    expect(find.byType(DialogMutateMoneyObject), findsNothing);
  });

  testWidgets('change category applies the category typed in the picker', (WidgetTester tester) async {
    final Category rent = Data().categories.addNewCategory(name: 'Rent');
    final Transaction t = createTestTransaction(checking, 'Landlord');
    await pumpTransactions(tester);

    await runFromMenu(tester, 'Landlord', AppTranslationKeys.changeCategory);
    await typeInPicker(tester, const Key('key_pick_category'), 'Rent');
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
    await tester.pumpAndSettle();

    expect(t.fieldCategoryId.value, rent.uniqueId);
  });

  testWidgets('change category without a category picked changes nothing', (WidgetTester tester) async {
    final Category food = Data().categories.addNewCategory(name: 'Food');
    final Transaction t = createTestTransaction(checking, 'Grocer', category: food);
    await pumpTransactions(tester);

    await runFromMenu(tester, 'Grocer', AppTranslationKeys.changeCategory);
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
    await tester.pumpAndSettle();

    expect(t.fieldCategoryId.value, food.uniqueId);
    expect(find.byKey(const Key('key_pick_category')), findsNothing);
  });

  testWidgets('change payee gives the picked payee to the selection, leaving transfers alone', (
    WidgetTester tester,
  ) async {
    final Transaction grocer = createTestTransaction(checking, 'Grocer');
    final Transaction transfer = createTestTransaction(checking, 'Savings', isTransfer: true);
    final int transferPayee = transfer.fieldPayee.value;
    Data().payees.getOrCreate('Market', fireNotification: false);
    await pumpTransactions(tester);
    final TransactionAction changePayee = transactionActions.firstWhere(
      (TransactionAction action) => action.label == AppL10n.tr(AppTranslationKeys.changePayee),
    );

    changePayee.run(tester.element(find.byType(ViewTransactions)), <Transaction>[grocer, transfer]);
    await tester.pumpAndSettle();
    await typeInPicker(tester, const Key('key_pick_payee'), 'Market');
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
    await tester.pumpAndSettle();

    expect(grocer.fieldPayee.value, Data().payees.getByName('Market')!.uniqueId);
    expect(transfer.fieldPayee.value, transferPayee);
  });

  testWidgets('change payee without a payee picked changes nothing', (WidgetTester tester) async {
    final Transaction grocer = createTestTransaction(checking, 'Grocer');
    final int payee = grocer.fieldPayee.value;
    await pumpTransactions(tester);

    await runFromMenu(tester, 'Grocer', AppTranslationKeys.changePayee);
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
    await tester.pumpAndSettle();

    expect(grocer.fieldPayee.value, payee);
    expect(find.byKey(const Key('key_pick_payee')), findsNothing);
  });

  testWidgets('find similar payees lists the payees that look like the selected one, wide and narrow', (
    WidgetTester tester,
  ) async {
    final Transaction amazon = createTestTransaction(checking, 'Amazon');
    createTestTransaction(checking, 'AMAZON.COM');
    await pumpTransactions(tester);

    await runFromMenu(tester, 'Amazon', AppTranslationKeys.findSimilarPayees);
    expect(find.byType(SimilarPayeesDialog), findsOneWidget);
    expect(find.text('Payees similar to "Amazon"'), findsOneWidget);
    Navigator.of(tester.element(find.byType(SimilarPayeesDialog))).pop();
    await tester.pumpAndSettle();

    // In a phone-wide window the dialog still fits
    await pumpTestApp(tester, services, const SizedBox(), size: const Size(360, 700));
    final TransactionAction findSimilar = transactionActions.firstWhere(
      (TransactionAction action) => action.label == AppL10n.tr(AppTranslationKeys.findSimilarPayees),
    );
    findSimilar.run(tester.element(find.byType(SizedBox).first), <Transaction>[amazon]);
    await tester.pumpAndSettle();
    expect(find.byType(SimilarPayeesDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
