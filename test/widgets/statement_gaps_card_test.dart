import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/suggestion_group_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestions_panel.dart';
import 'package:money/views/home/ai/suggestions/suggestion_item_tile_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
    BookkeepingAdvisor.instance.reset();
  });

  tearDown(() => disposeTestServices(services));

  /// Adds a closed card with a charge every month of 2024 but April and May, which were never downloaded.
  Account addCardMissingTwoMonths() {
    final Account card = createTestAccount('Visa')
      ..fieldType.value = AccountType.credit
      ..isOpen = false;
    for (final int month in <int>[1, 2, 3, 6, 7, 8, 9, 10, 11, 12]) {
      createAiTestTransaction(card, payee: 'Grocer', amount: -10, date: DateTime(2024, month, 15));
    }
    // Closed owing its charges: closed at zero, it would miss nothing
    card.balance = -100;
    return card;
  }

  /// Opens the group of the account named [name].
  Future<void> openGroup(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  testWidgets('the panel says every statement is there when nothing is missing', (WidgetTester tester) async {
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()));

    expect(find.text("No missing statements: every account's statements are up to date."), findsOneWidget);
  });

  testWidgets('an account is a collapsed group saying what is missing; opened, a gap opens in the account', (
    WidgetTester tester,
  ) async {
    addCardMissingTwoMonths();
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
      size: const Size(1000, 700),
    );

    // Collapsed: the account, its count of gaps and what kinds they are
    expect(find.text('Visa'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('No transactions downloaded'), findsOneWidget);
    expect(find.text('Show in account'), findsNothing);

    await openGroup(tester, 'Visa');
    expect(find.text('From 2024-04-01 to 2024-05-31 · Missing statements: 2'), findsOneWidget);

    await tester.tap(find.text('Show in account'));
    await tester.pumpAndSettle();

    expect(services.navigationController.currentView, ViewId.viewAccounts);
  });

  for (final double width in <double>[1000, 360]) {
    testWidgets('an open account is copied as text with all its gaps, $width wide', (WidgetTester tester) async {
      final List<String> copied = recordClipboard(tester);
      addCardMissingTwoMonths();
      await pumpTestApp(
        tester,
        services,
        BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
        size: Size(width, 700),
      );
      expect(find.byTooltip('Copy to clipboard'), findsNothing);

      await openGroup(tester, 'Visa');
      await tester.tap(find.byTooltip('Copy to clipboard'));
      await tester.pumpAndSettle();

      expect(copied, <String>[
        'Visa (1)\n'
            'No transactions downloaded\n'
            '\n'
            '- No transactions downloaded · From 2024-04-01 to 2024-05-31 · Missing statements: 2',
      ]);
      expect(tester.takeException(), isNull);
      await dismissSnackBars(tester);
    });
  }

  testWidgets('a card left unpaid says since when, with how many statements', (WidgetTester tester) async {
    final Account card = addCardMissingTwoMonths();
    card.firstUnbalancedTransactionId = Data().transactions
        .iterableList()
        .firstWhere((Transaction t) => t.fieldDateTime.value!.month == 9)
        .uniqueId;
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
      size: const Size(1000, 700),
    );

    expect(find.text('No transactions downloaded · Card balance not paid off'), findsOneWidget);
    await openGroup(tester, 'Visa');
    expect(find.text('Card balance not paid off'), findsOneWidget);
    expect(find.text('From 2024-09-15 to 2024-12-15 · Statements not paid off: 4'), findsOneWidget);
  });

  /// Adds a closed card named [name] with a charge imported twice, and returns the copy.
  Transaction addChargeImportedTwice({String name = 'Visa'}) {
    final Account card = createTestAccount(name)
      ..fieldType.value = AccountType.credit
      ..isOpen = false;
    createAiTestTransaction(card, payee: 'Grocer', amount: -10, date: DateTime(2024, 6, 1)).fieldFitid.value = 'A1';
    return createAiTestTransaction(card, payee: 'Grocer', amount: -10, date: DateTime(2024, 6, 2))
      ..fieldFitid.value = 'A1';
  }

  testWidgets('what keeps statements from balancing comes first, each with its fix: a copy is deleted', (
    WidgetTester tester,
  ) async {
    final Transaction copy = addChargeImportedTwice();
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
      size: const Size(1000, 700),
    );

    await openGroup(tester, 'Transactions imported twice');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(copy.isDeleted, isTrue);
  });

  testWidgets('all the copies of an account are deleted at once after confirmation', (WidgetTester tester) async {
    final Transaction copy = addChargeImportedTwice();
    final Transaction second = createAiTestTransaction(
      copy.instanceOfAccount!,
      payee: 'Grocer',
      amount: -10,
      date: DateTime(2024, 6, 3),
    )..fieldFitid.value = 'A1';
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
      size: const Size(1000, 700),
    );

    await openGroup(tester, 'Transactions imported twice');
    await tester.tap(find.widgetWithText(CupertinoButton, 'Delete the copies'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Delete the copies').last);
    await tester.pumpAndSettle();

    expect(copy.isDeleted && second.isDeleted, isTrue);
  });

  /// Adds a closed card left owing 100, and the card replacing it, whose first payment pays that too; returns both.
  (Account, Account) addReplacedCard() {
    final Account old = createTestAccount('Old card')
      ..fieldType.value = AccountType.credit
      ..isOpen = false;
    final Account next = createTestAccount('New card')..fieldType.value = AccountType.credit;
    createAiTestTransaction(old, payee: 'Grocer', amount: -100, date: DateTime(2024, 1, 5));
    createAiTestTransaction(next, payee: 'Grocer', amount: -30, date: DateTime(2024, 2, 3));
    createAiTestTransaction(next, payee: 'Payment', amount: 130, date: DateTime(2024, 3, 1));
    return (old, next);
  }

  testWidgets('the balance left on a replaced card is moved from its row in one click', (WidgetTester tester) async {
    final (Account old, Account _) = addReplacedCard();
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
      size: const Size(1000, 700),
    );

    await openGroup(tester, 'Balance left on a replaced card');
    await tester.tap(find.text('Record'));
    await tester.pumpAndSettle();

    expect(
      Data().getTransactions().where((Transaction t) => t.fieldAccountId.value == old.uniqueId && t.isTransfer),
      hasLength(1),
    );
  });

  testWidgets('the balance left on a replaced card is moved to its successor after confirmation', (
    WidgetTester tester,
  ) async {
    final (Account old, Account next) = addReplacedCard();
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
      size: const Size(1000, 700),
    );

    await openGroup(tester, 'Balance left on a replaced card');
    await tester.tap(find.widgetWithText(CupertinoButton, 'Record the transfer'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Record the transfer').last);
    await tester.pumpAndSettle();

    final Transaction transfer = Data().getTransactions().firstWhere(
      (Transaction t) => t.fieldAccountId.value == old.uniqueId && t.isTransfer,
    );
    expect(transfer.relatedAccount, next);
    expect(transfer.fieldAmount.value.asDouble(), 100);
    expect(transfer.fieldDateTime.value, DateTime(2024, 2, 3));
  });

  testWidgets('on a narrow panel a copy is deleted with an icon button, without overflow', (
    WidgetTester tester,
  ) async {
    addChargeImportedTwice();
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
      size: const Size(360, 700),
    );
    await openGroup(tester, 'Transactions imported twice');

    expect(find.byTooltip('Delete'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a narrow panel the button is an icon whose tooltip is its caption, without overflow', (
    WidgetTester tester,
  ) async {
    addCardMissingTwoMonths();
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
      size: const Size(360, 700),
    );
    await openGroup(tester, 'Visa');

    expect(find.text('Show in account'), findsNothing);
    expect(find.byTooltip('Show in account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a gap row is framed like a suggestion row, its button in the same column, and the row opens it', (
    WidgetTester tester,
  ) async {
    addChargeImportedTwice(name: 'Amex');
    addCardMissingTwoMonths();
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.statements, data: Data()),
      size: const Size(1000, 900),
    );
    await openGroup(tester, 'Transactions imported twice');
    await openGroup(tester, 'Visa');

    // A gap is a warning, like the suggestions that keep statements from balancing
    final BuildContext context = tester.element(find.text('Visa'));
    expect(
      tester.widgetList<Icon>(find.byIcon(CupertinoIcons.exclamationmark_triangle)).map((Icon icon) => icon.color),
      everyElement(getColorTheme(context).error),
    );
    expect(find.byIcon(CupertinoIcons.exclamationmark_triangle), findsNWidgets(2));
    // Both rows sit in the same frame, their buttons ending at the same edge
    expect(find.byType(SuggestionItemFrame), findsNWidgets(2));
    expect(
      tester.getTopRight(find.widgetWithText(MyButton, 'Show in account')).dx,
      moreOrLessEquals(tester.getTopRight(find.widgetWithText(MyButton, 'Delete')).dx),
    );

    await tester.tap(find.text('From 2024-04-01 to 2024-05-31 · Missing statements: 2'));
    await tester.pumpAndSettle();
    expect(services.navigationController.currentView, ViewId.viewAccounts);
  });

  test('the statements group counts its suggestions and the statement gaps listed with them', () {
    addChargeImportedTwice(name: 'Amex');
    addCardMissingTwoMonths();

    expect(BookkeepingAdvisor.instance.suggestionsOf(SuggestionGroup.statements), hasLength(1));
    expect(BookkeepingAdvisor.instance.statementGaps, hasLength(1));
    expect(BookkeepingAdvisor.instance.countOf(SuggestionGroup.statements), 2);
    expect(BookkeepingAdvisor.instance.countOf(SuggestionGroup.transfers), 0);
  });
}
