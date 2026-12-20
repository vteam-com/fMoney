import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/dialogs/mutate_money_object_dialog.dart';
import 'package:money/shared/presentation/entity_widgets/transaction_widgets_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/pickers/payee_or_transfer_picker_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// Width of a phone screen.
const double _narrowWidth = 360;

/// The window widths every layout is checked at.
const List<double> _widths = <double>[1100, _narrowWidth];

void main() {
  late AppServices services;
  late Account checking;
  late Account savings;
  late Category food;
  late Category rent;

  setUp(() {
    resetTestData();
    services = createTestServices();
    checking = createTestAccount();
    savings = createTestAccount('Savings');
    food = createTestCategory('Food');
    rent = createTestCategory('Rent');
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps [page] in the test app, in a window [width] wide.
  Future<void> pumpAt(WidgetTester tester, Widget page, double width) async {
    await pumpTestApp(tester, services, page, size: Size(width, testWindowSize.height));
  }

  /// Pumps the list cell [transaction] shows for [field], in a window [width] wide.
  Future<void> pumpCell(WidgetTester tester, Transaction transaction, AnyField field, double width) => pumpAt(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: 200, child: buildTransactionFieldDisplayWidget(transaction, field)),
    ),
    width,
  );

  group('the status cell', () {
    /// Adds a Grocer transaction in Food, unchanged since loaded from the file.
    Transaction addSavedTransaction() =>
        createTestTransaction(checking, 'Grocer', category: food)..mutation = MutationType.none;

    /// Taps the status letter of the cell.
    Future<void> tapStatus(WidgetTester tester) async {
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
    }

    for (final double width in _widths) {
      testWidgets('clears a transaction, and a second tap puts its status back, at $width wide', (
        WidgetTester tester,
      ) async {
        final Transaction transaction = addSavedTransaction();
        await pumpCell(tester, transaction, transaction.fieldStatus, width);

        await tapStatus(tester);
        expect(transaction.fieldStatus.value, TransactionStatus.cleared);
        expect(transaction.mutation, MutationType.changed);

        expect(DataAccess.trackMutations.changed, 1);

        await tapStatus(tester);
        expect(transaction.fieldStatus.value, TransactionStatus.none);
        expect(transaction.mutation, MutationType.none, reason: 'nothing is left to save');
        expect(DataAccess.trackMutations.changed, 0);
        expect(transaction.valueBeforeEdit, isNull, reason: 'a later edit compares with the file again');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('putting the status back keeps the other pending edits', (WidgetTester tester) async {
      final Transaction transaction = addSavedTransaction();
      await pumpCell(tester, transaction, transaction.fieldStatus, testWindowSize.width);

      await tapStatus(tester);
      transaction.mutateField(transaction.fieldMemo.name, 'weekly shop', false);
      await tapStatus(tester);

      expect(transaction.fieldStatus.value, TransactionStatus.none);
      expect(transaction.mutation, MutationType.changed);
    });

    testWidgets('leaves a reconciled transaction alone and says why', (WidgetTester tester) async {
      final Transaction transaction = createTestTransaction(checking, 'Grocer', category: food);
      transaction.fieldStatus.value = TransactionStatus.reconciled;
      await pumpCell(tester, transaction, transaction.fieldStatus, testWindowSize.width);

      await tapStatus(tester);

      expect(transaction.fieldStatus.value, TransactionStatus.reconciled);
      expect(find.text(AppL10n.tr(AppTranslationKeys.reconciledStatusLocked)), findsOneWidget);
      await dismissSnackBars(tester);
    });
  });

  group('the category cell of an uncategorized transaction with a suggestion', () {
    /// Adds an uncategorized transaction for which Food is suggested.
    Transaction addSuggestedTransaction() {
      final Transaction transaction = createTestTransaction(checking, 'Grocer');
      transaction.possibleMatchingCategoryId = food.uniqueId;
      return transaction;
    }

    for (final double width in _widths) {
      testWidgets('approving the suggestion sets its category at $width wide', (WidgetTester tester) async {
        final Transaction transaction = addSuggestedTransaction();
        await pumpCell(tester, transaction, transaction.fieldCategoryId, width);

        await tester.tap(find.byIcon(CupertinoIcons.hand_thumbsup));
        // The cell fades out, then shows a busy indicator while the change is recorded.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 20));

        expect(transaction.fieldCategoryId.value, food.uniqueId);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('choosing another category from the list sets that one', (WidgetTester tester) async {
      final Transaction transaction = addSuggestedTransaction();
      await pumpCell(tester, transaction, transaction.fieldCategoryId, testWindowSize.width);

      await tester.tap(find.byIcon(CupertinoIcons.chevron_down));
      await tester.pumpAndSettle();
      expect(transaction.possibleMatchingCategoryId, -1, reason: 'choosing drops the suggestion');
      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();

      expect(transaction.fieldCategoryId.value, rent.uniqueId);
    });
  });

  testWidgets('the transfer hint says so when its counterpart no longer matches', (WidgetTester tester) async {
    final Transaction outgoing = createTestTransaction(checking, 'Bank')..fieldAmount.value.setAmount(-42);
    final Transaction incoming = createTestTransaction(savings, 'Bank')..fieldAmount.value.setAmount(42);
    await pumpCell(tester, outgoing, outgoing.fieldPayee, testWindowSize.width);
    expect(find.byIcon(CupertinoIcons.lightbulb), findsOneWidget);

    // The counterpart is edited while the hint is still shown.
    incoming.fieldAmount.value.setAmount(43);
    await tester.tap(find.byIcon(CupertinoIcons.lightbulb));
    await tester.pumpAndSettle();

    expect(find.text(AppL10n.tr(AppTranslationKeys.noMatchingTransactions)), findsOneWidget);
    expect(find.text(AppL10n.tr(AppTranslationKeys.sender)), findsNothing);
    await dismissSnackBars(tester);
  });

  group('the transaction editor', () {
    /// Opens the editor of [transaction] in a window [width] wide.
    Future<void> edit(WidgetTester tester, Transaction transaction, {double width = 1100}) async {
      await pumpAt(tester, const Text('home'), width);
      myShowDialogAndActionsForMoneyObject(title: 'Transaction', moneyObject: transaction);
      await tester.pumpAndSettle();
    }

    /// Types [text] in the payee or account box of the payee-or-transfer picker.
    Future<void> typeInPicker(WidgetTester tester, String text) async {
      await tester.enterText(
        find.descendant(of: find.byType(PickPayeeOrTransfer), matching: find.byType(EditableText)),
        text,
      );
      await tester.pumpAndSettle();
    }

    for (final double width in _widths) {
      testWidgets('a suggested category of the payee sets it at $width wide', (WidgetTester tester) async {
        createTestTransaction(checking, 'Grocer', category: food);
        createTestTransaction(checking, 'Grocer', category: food);
        final Transaction transaction = createTestTransaction(checking, 'Grocer');
        await edit(tester, transaction, width: width);

        await tester.tap(find.widgetWithText(MyButton, 'Food'));
        await tester.pumpAndSettle();

        expect(transaction.fieldCategoryId.value, food.uniqueId);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('typing a known payee switches the transaction to it', (WidgetTester tester) async {
      final Transaction transaction = createTestTransaction(checking, 'Grocer');
      createTestTransaction(checking, 'Landlord', category: rent);
      await edit(tester, transaction);

      await typeInPicker(tester, 'Somebody new');
      expect(transaction.payeeName, 'Grocer', reason: 'an unknown name changes nothing yet');

      await typeInPicker(tester, 'Landlord');
      expect(transaction.payeeName, 'Landlord');
      expect(transaction.fieldCategoryId.value, rent.uniqueId, reason: "the payee's usual category comes along");
    });

    testWidgets('picking Transfer and an account makes it a transfer on Apply', (WidgetTester tester) async {
      final Transaction transaction = createTestTransaction(checking, 'Grocer')..fieldAmount.value.setAmount(-50);
      await edit(tester, transaction);

      await tester.tap(
        find.descendant(
          of: find.byType(PickPayeeOrTransfer),
          matching: find.text(AppL10n.tr(AppTranslationKeys.transfer)),
        ),
      );
      await tester.pumpAndSettle();
      await typeInPicker(tester, 'Savings');
      expect(transaction.editingTransferAccount, savings);
      expect(transaction.fieldPayee.value, -1);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
      await tester.pumpAndSettle();

      expect(transaction.instanceOfTransfer?.receiverAccount, savings);
      await dismissSnackBars(tester);
    });

    testWidgets('the merge button closes the editor and offers to merge the payee', (WidgetTester tester) async {
      final Transaction transaction = createTestTransaction(checking, 'Grocer');
      createTestTransaction(checking, 'Grocer');
      await edit(tester, transaction);

      await tester.tap(find.byKey(Constants.keyMergeButton));
      await tester.pumpAndSettle();

      expect(find.byType(PickPayeeOrTransfer), findsNothing);
      expect(
        find.text(AppL10n.tr(AppTranslationKeys.mergeTransactionsCount, params: <String, String>{'count': '2'})),
        findsOneWidget,
      );
      expect(Data().transactions.iterableList().length, 2);
    });
  });
}
