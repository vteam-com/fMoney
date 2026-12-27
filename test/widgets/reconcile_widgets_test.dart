import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/reconcile_service.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/panels/dialogs/reconcile_dialog.dart';
import 'package:money/views/panels/list/reconcile_bar_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late Account checking;

  setUp(() {
    resetTestData();
    checking = createTestAccount()..fieldOpeningBalance.value.setAmount(100);
  });

  testWidgets('the dialog starts a reconciliation once the statement date and balance are valid', (
    WidgetTester tester,
  ) async {
    ReconcileService? started;
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    showReconcileDialog(
      context: tester.element(find.byType(Scaffold)),
      account: checking,
      data: Data(),
      onStart: (ReconcileService session) => started = session,
    );
    await tester.pumpAndSettle();

    /// Whether the Start button can be pressed.
    bool canStart() => tester.widget<MyButton>(find.widgetWithText(MyButton, 'Start')).onPressed != null;

    expect(find.text('Never'), findsOneWidget);
    expect(canStart(), isFalse);

    final Finder dateInput = find.byType(CupertinoTextField).first;
    final Finder balanceInput = find.byType(CupertinoTextField).last;
    await tester.enterText(balanceInput, '1,234.50');
    await tester.pump();
    expect(canStart(), isTrue);

    await tester.enterText(dateInput, 'not a date');
    await tester.pump();
    expect(canStart(), isFalse);

    await tester.enterText(dateInput, '2024-05-31');
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(started, isNotNull);
    expect(started!.account, same(checking));
    expect(started!.statementDate, DateTime(2024, 5, 31));
    expect(started!.statementBalance, 1234.50);
    expect(find.byType(ReconcileDialog), findsNothing);
  });

  testWidgets('the bar offers Finish only once the cleared balance matches the statement', (
    WidgetTester tester,
  ) async {
    final Transaction transaction = Transaction(
      date: DateTime(2024, 5, 10),
      status: TransactionStatus.none,
      accountId: checking.uniqueId,
    );
    transaction.fieldAmount.value.setAmount(20);
    Data().appendNewTransaction(transaction, fireNotification: false);

    int cancelled = 0;
    int finished = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReconcileBar(
            session: ReconcileService(
              account: checking,
              data: Data(),
              statementDate: DateTime(2024, 5, 31),
              statementBalance: 120,
            ),
            onCancel: () => cancelled++,
            onFinish: () => finished++,
            onFinishAndNext: () {},
          ),
        ),
      ),
    );

    expect(find.text(dateToString(DateTime(2024, 5, 31))), findsOneWidget);
    expect(find.text('Finish'), findsNothing);

    // What the status column does when the user clicks it
    transaction.mutateField(transaction.fieldStatus.name, TransactionStatus.cleared, false);
    await tester.pump();
    expect(find.text('Finish'), findsOneWidget);

    await tester.tap(find.text('Finish'));
    await tester.tap(find.text('Cancel'));
    expect(finished, 1);
    expect(cancelled, 1);
  });

  testWidgets('the dialog starts on the next statement and can take everything to date', (WidgetTester tester) async {
    createTestTransaction(checking, 'Employer', amount: 20, date: DateTime(2024, 5, 10));
    ReconcileService? started;
    await pumpDialogOpener(
      tester,
      (BuildContext context) => showReconcileDialog(
        context: context,
        account: checking,
        data: Data(),
        onStart: (ReconcileService session) => started = session,
      ),
      size: const Size(360, 800),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('2024-05-31'), findsOneWidget);

    await tester.enterText(find.byType(CupertinoTextField).last, '120');
    await tester.tap(find.text('Everything to date'));
    await tester.pumpAndSettle();
    final DateTime today = DateTime.now().startOfDay;
    expect(find.text(dateToString(today)), findsOneWidget);
    await tester.tap(find.text('Next statement'));
    await tester.pumpAndSettle();
    expect(find.text('2024-05-31'), findsOneWidget);
    await tester.tap(find.text('Everything to date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(started!.statementDate, today);
    expect(started!.statementBalance, 120, reason: 'changing the date keeps the balance');
  });

  for (final double width in <double>[360, 1200]) {
    testWidgets('the bar clears all, undoes it and finishes at ${width.toInt()} wide', (WidgetTester tester) async {
      setTestWindowSize(tester, Size(width, 800));
      final Transaction transaction = createTestTransaction(
        checking,
        'Employer',
        amount: 20,
        status: TransactionStatus.electronic,
      );
      createTestTransaction(checking, 'Employer', amount: 20, date: DateTime(2024, 6, 1));
      int next = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReconcileBar(
              session: ReconcileService(
                account: checking,
                data: Data(),
                statementDate: DateTime(2024, 5, 31),
                statementBalance: 120,
              ),
              onCancel: () {},
              onFinish: () {},
              onFinishAndNext: () => next++,
            ),
          ),
        ),
      );

      /// Expects the button captioned [caption] to end the actions, at the right edge of the bar.
      void expectAtRightEdge(String caption) {
        final double right = tester.getRect(find.widgetWithText(MyButton, caption)).right;
        expect(right, closeTo(width - SizeForPadding.normal, 1));
      }

      expect(tester.widget<MyButton>(find.widgetWithText(MyButton, 'Clear all')).isPrimary, isTrue);
      expect(find.textContaining('Everything up to the statement date matches'), findsOneWidget);
      expectAtRightEdge('Clear all');

      await tester.tap(find.text('Clear all'));
      await tester.pump();
      expect(transaction.fieldStatus.value, TransactionStatus.cleared);
      expectAtRightEdge('Finish');
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Finish and next'));
      expect(next, 1);

      await tester.tap(find.text('Undo clear all'));
      await tester.pump();
      expect(transaction.fieldStatus.value, TransactionStatus.electronic);
      expect(find.text('Finish'), findsNothing);
      expect(find.text('Clear all'), findsOneWidget);
    });
  }
}
