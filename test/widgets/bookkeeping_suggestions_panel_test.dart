import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/suggestion_group_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/dialogs/pick_category_dialog.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestion_card.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestions_panel.dart';
import 'package:money/views/home/ai/suggestions/suggestion_item_tile_widget.dart';
import 'package:money/views/home/ai/suggestions/suggestions_badge_widget.dart';
import 'package:money/views/home/ai/suggestions/transfer_pair_tile_widget.dart';
import 'package:money/widgets/pickers/token_text_widget.dart';
import 'package:money/widgets/pure/circle_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
    BookkeepingAdvisor.instance.reset();
  });

  tearDown(() => disposeTestServices(services));

  /// Adds a monthly salary for 2024 and a house bought then sold, which the Assistant flags.
  void addHousePurchaseAndSale() {
    final Account checking = createTestAccount();
    final Category salary = Data().categories.addNewCategory(name: 'Salary', type: CategoryType.income);
    final Category house = Data().categories.addNewCategory(name: 'House', type: CategoryType.expense);
    for (int month = 1; month <= 12; month++) {
      createTestTransaction(checking, 'Employer', category: salary)
        ..fieldAmount.value.setAmount(1000)
        ..fieldDateTime.value = DateTime(2024, month);
    }
    createTestTransaction(checking, 'Notary', category: house).fieldAmount.value.setAmount(-300000);
    createTestTransaction(checking, 'Buyer', category: house).fieldAmount.value.setAmount(350000);
  }

  testWidgets('the panel says the books look tidy when there is nothing to suggest', (WidgetTester tester) async {
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    expect(find.text('No suggestions: your bookkeeping looks tidy.'), findsOneWidget);
  });

  testWidgets('the panel lists a suggestion with its transactions, and dismissing hides it', (
    WidgetTester tester,
  ) async {
    addHousePurchaseAndSale();
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.assetsAndLoans, data: Data()),
    );

    expect(find.text('Large amounts that look like buying, selling or borrowing'), findsOneWidget);
    final Finder title = find.text('House');
    expect(title, findsOneWidget);
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.text('Notary'), findsOneWidget);
    expect(find.text('Convert to transfers…'), findsOneWidget);

    // The total, in the currency, ends where the amounts of the rows end
    final double totalRight = tester.getTopRight(find.text(r'$650,000.00')).dx;
    expect(tester.getTopRight(find.text(r'-$300,000.00')).dx, moreOrLessEquals(totalRight));
    expect(tester.getTopRight(find.text(r'$350,000.00')).dx, moreOrLessEquals(totalRight));
    // The fix buttons line up in their own column, whatever the width of the amounts
    final List<double> buttonsLeft = tester
        .widgetList<MyButton>(find.widgetWithText(MyButton, 'Convert to transfer…'))
        .map((MyButton button) => tester.getTopLeft(find.byWidget(button)).dx)
        .toList();
    expect(buttonsLeft, hasLength(2));
    expect(buttonsLeft.first, moreOrLessEquals(buttonsLeft.last));
    // with the standard gap between each amount and its button
    expect(buttonsLeft.first - tester.getTopRight(find.text(r'-$300,000.00')).dx, greaterThanOrEqualTo(8));
    // The dates lead the rows as large as the amounts, as they are what the user looks for
    expect(
      (tester.widget<ListTile>(find.ancestor(of: find.text('Notary'), matching: find.byType(ListTile))).leading!
              as Text)
          .style
          ?.fontSize,
      tester.widget<Text>(find.text(r'-$300,000.00')).style?.fontSize,
    );
    // The amounts are the standard ones: red going out, green coming in
    final BuildContext context = tester.element(find.text('Notary'));
    expect(
      tester.widget<Text>(find.text(r'-$300,000.00')).style?.color,
      context.colorTheme.getColorForState(ColorState.error),
    );
    expect(
      tester.widget<Text>(find.text(r'$350,000.00')).style?.color,
      context.colorTheme.getColorForState(ColorState.success),
    );

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text('No suggestions: your bookkeeping looks tidy.'), findsOneWidget);
  });

  testWidgets('linking one transfer pair animates its row away and links only that pair', (WidgetTester tester) async {
    final Account checking = createTestAccount();
    final Account savings = createTestAccount('Savings');
    final Transaction sent = createTestTransaction(checking, 'Bank')
      ..fieldAmount.value.setAmount(-500)
      ..fieldDateTime.value = DateTime(2024, 6, 3);
    final Transaction received = createTestTransaction(savings, 'Bank')
      ..fieldAmount.value.setAmount(500)
      ..fieldDateTime.value = DateTime(2024, 6, 4);
    final Transaction otherSent = createTestTransaction(checking, 'Bank')
      ..fieldAmount.value.setAmount(-700)
      ..fieldDateTime.value = DateTime(2024, 8, 3);
    createTestTransaction(savings, 'Bank')
      ..fieldAmount.value.setAmount(700)
      ..fieldDateTime.value = DateTime(2024, 8, 4);
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    await tester.tap(find.text('Savings'));
    await tester.pumpAndSettle();
    expect(find.byType(TransferPairTile), findsNWidgets(2));

    await tester.tap(find.widgetWithText(MyButton, 'Link').first);
    await tester.pump(); // the animation starts on this frame
    await tester.pump(const Duration(milliseconds: 300));
    // Mid-animation the arrow has become a link, and nothing is linked yet
    expect(find.byIcon(CupertinoIcons.link), findsWidgets);
    expect(sent.isTransfer, isFalse);

    await tester.pumpAndSettle();
    expect(sent.isTransfer, isTrue);
    expect(received.isTransfer, isTrue);
    expect(otherSent.isTransfer, isFalse);
    // The card stays open with the remaining pair
    expect(find.byType(TransferPairTile), findsOneWidget);
  });

  testWidgets('the arrows of transfer cards line up, whatever the length of the sending account', (
    WidgetTester tester,
  ) async {
    final Account short = createTestAccount('A');
    final Account long = createTestAccount('A much longer account name');
    final Account savings = createTestAccount('Savings');
    for (final (Account from, double amount) in <(Account, double)>[(short, 500), (long, 700)]) {
      createTestTransaction(from, 'Bank')
        ..fieldAmount.value.setAmount(-amount)
        ..fieldDateTime.value = DateTime(2024, 6, 3);
      createTestTransaction(savings, 'Bank')
        ..fieldAmount.value.setAmount(amount)
        ..fieldDateTime.value = DateTime(2024, 6, 4);
    }
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    final List<double> arrows = tester
        .widgetList<Icon>(find.byIcon(CupertinoIcons.arrow_right))
        .map((Icon icon) => tester.getTopLeft(find.byWidget(icon)).dx)
        .toList();
    expect(arrows, hasLength(2));
    expect(arrows.first, moreOrLessEquals(arrows.last));
  });

  testWidgets('the badge counts the suggestions waiting', (WidgetTester tester) async {
    addHousePurchaseAndSale();
    await pumpTestApp(tester, services, const SuggestionsBadge(child: Icon(Icons.chat)));

    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('a category suggestion lists its categories and applies its fix after confirmation', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    final Category misc = Data().categories.addNewCategory(name: 'Misc', type: CategoryType.none);
    createTestTransaction(checking, 'Shop', category: misc).fieldAmount.value.setAmount(-30);
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.categories, data: Data()));

    await tester.tap(find.text('Categories that are neither income nor expense'));
    await tester.pumpAndSettle();
    final Finder row = find.ancestor(of: find.byType(MyCircle), matching: find.byType(ListTile));
    expect(tester.widget<TokenText>(find.descendant(of: row, matching: find.byType(TokenText))).text, 'Misc');
    expect(find.descendant(of: row, matching: find.textContaining('→ ')), findsOneWidget);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Set the suggested types'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Set the suggested types').last);
    await tester.pumpAndSettle();

    expect(misc.fieldType.value, CategoryType.expense);
    expect(find.text('No suggestions: your bookkeeping looks tidy.'), findsOneWidget);
  });

  /// Adds a payee whose transactions are in Food, one of them uncategorized, and an untyped category Misc.
  void addUncategorizedGrocerAndUntypedMisc() {
    final Account checking = createTestAccount();
    final Category food = Data().categories.addNewCategory(name: 'Food', type: CategoryType.expense);
    Data().categories.addNewCategory(name: 'Rent', type: CategoryType.expense);
    final Category misc = Data().categories.addNewCategory(name: 'Misc', type: CategoryType.none);
    createTestTransaction(checking, 'Grocer', category: food).fieldAmount.value.setAmount(-50);
    createTestTransaction(checking, 'Grocer').fieldAmount.value.setAmount(-40);
    createTestTransaction(checking, 'Shop', category: misc).fieldAmount.value.setAmount(-30);
    Data().updateAll();
  }

  testWidgets('the headers line up: a count chip of fixed width, then the subject over the summary', (
    WidgetTester tester,
  ) async {
    addUncategorizedGrocerAndUntypedMisc();
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.categories, data: Data()));

    final Finder uncategorized = find.text('Uncategorized transactions whose payee usually has this category');
    final Finder untyped = find.text('Categories that are neither income nor expense');
    expect(tester.getTopLeft(uncategorized).dx, moreOrLessEquals(tester.getTopLeft(untyped).dx));

    // The subject of the uncategorized suggestion is the category, in its color
    final Finder header = find.ancestor(of: uncategorized, matching: find.byType(ListTile));
    expect(find.descendant(of: header, matching: find.byType(MyCircle)), findsOneWidget);
    expect(tester.widget<TokenText>(find.descendant(of: header, matching: find.byType(TokenText))).text, 'Food');
  });

  testWidgets('applying a category shows the suggested one and lets the user pick another', (
    WidgetTester tester,
  ) async {
    addUncategorizedGrocerAndUntypedMisc();
    final Transaction uncategorized = Data().transactions.iterableList().firstWhere(
      (Transaction t) => t.fieldCategoryId.value == -1,
    );
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.categories, data: Data()));

    await tester.tap(find.text('Uncategorized transactions whose payee usually has this category'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CupertinoButton, 'Apply category'));
    await tester.pumpAndSettle();

    final Finder chooser = find.byType(PickCategoryChooser);
    expect(tester.widget<TokenText>(find.descendant(of: chooser, matching: find.byType(TokenText))).text, 'Food');

    await tester.enterText(find.descendant(of: chooser, matching: find.byType(CupertinoTextField)), 'Rent');
    await tester.pumpAndSettle();
    expect(tester.widget<TokenText>(find.descendant(of: chooser, matching: find.byType(TokenText))).text, 'Rent');

    await tester.tap(find.widgetWithText(MyButton, 'Apply category').last);
    await tester.pumpAndSettle();
    expect(uncategorized.fieldCategoryId.value, Data().categories.getByName('Rent')!.uniqueId);
  });

  testWidgets('each group lists only its own suggestions', (WidgetTester tester) async {
    addHousePurchaseAndSale();
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.categories, data: Data()));

    expect(find.text('No suggestions: your bookkeeping looks tidy.'), findsOneWidget);
  });

  testWidgets('one click applies the suggested category to just one transaction, with an animation', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    final Category food = Data().categories.addNewCategory(name: 'Food', type: CategoryType.expense);
    createTestTransaction(checking, 'Grocer', category: food).fieldAmount.value.setAmount(-50);
    final Transaction first = createTestTransaction(checking, 'Grocer')..fieldAmount.value.setAmount(-40);
    final Transaction second = createTestTransaction(checking, 'Grocer')..fieldAmount.value.setAmount(-30);
    Data().updateAll();
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.categories, data: Data()));

    await tester.tap(find.text('Uncategorized transactions whose payee usually has this category'));
    await tester.pumpAndSettle();
    expect(find.byType(SuggestionItemTile), findsNWidgets(2));

    await tester.tap(find.widgetWithText(MyButton, 'Apply').first);
    await tester.pump(); // the animation starts on this frame
    await tester.pump(const Duration(milliseconds: 200));
    // Mid-animation the row shows it is working, and nothing has changed yet
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    expect(first.fieldCategoryId.value, -1);

    await tester.pumpAndSettle();
    expect(first.fieldCategoryId.value, food.uniqueId);
    expect(second.fieldCategoryId.value, -1);
    // The card stays open with the remaining transaction
    expect(find.byType(SuggestionItemTile), findsOneWidget);
  });

  testWidgets('linking all the pairs at once plays the animation on every row before linking them', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    final Account savings = createTestAccount('Savings');
    final List<Transaction> sent = <Transaction>[
      for (final int month in <int>[6, 8])
        createTestTransaction(checking, 'Bank')
          ..fieldAmount.value.setAmount(-100.0 * month)
          ..fieldDateTime.value = DateTime(2024, month, 3),
    ];
    for (final int month in <int>[6, 8]) {
      createTestTransaction(savings, 'Bank')
        ..fieldAmount.value.setAmount(100.0 * month)
        ..fieldDateTime.value = DateTime(2024, month, 4);
    }
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    await tester.tap(find.text('Savings'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CupertinoButton, 'Link all as transfers'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Link all as transfers').last);
    await tester.pump(); // the first row starts after this frame, the second a little later
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.byType(CupertinoActivityIndicator), findsNWidgets(2));
    expect(sent.any((Transaction t) => t.isTransfer), isFalse);

    await tester.pumpAndSettle();
    expect(sent.every((Transaction t) => t.isTransfer), isTrue);
    expect(find.text('No suggestions: your bookkeeping looks tidy.'), findsOneWidget);
  });

  testWidgets('a category row sets the suggested type of just that category', (WidgetTester tester) async {
    final Account checking = createTestAccount();
    final Category misc = Data().categories.addNewCategory(name: 'Misc', type: CategoryType.none);
    final Category other = Data().categories.addNewCategory(name: 'Other', type: CategoryType.none);
    createTestTransaction(checking, 'Shop', category: misc).fieldAmount.value.setAmount(-30);
    createTestTransaction(checking, 'Shop', category: other).fieldAmount.value.setAmount(-20);
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.categories, data: Data()));

    await tester.tap(find.text('Categories that are neither income nor expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Set type').first);
    await tester.pumpAndSettle();

    expect(misc.fieldType.value, CategoryType.expense);
    expect(other.fieldType.value, CategoryType.none);
    expect(find.byType(SuggestionItemTile), findsOneWidget);
  });

  testWidgets('moving one large transaction asks for the account, then moves only it', (WidgetTester tester) async {
    addHousePurchaseAndSale();
    final Transaction purchase = Data().transactions.iterableList().firstWhere(
      (Transaction t) => t.getPayeeOrTransferCaption() == 'Notary',
    );
    final Transaction sale = Data().transactions.iterableList().firstWhere(
      (Transaction t) => t.getPayeeOrTransferCaption() == 'Buyer',
    );
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.assetsAndLoans, data: Data()),
    );

    await tester.tap(find.text('House'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Convert to transfer…').first);
    await tester.pumpAndSettle();
    expect(
      find.text('Convert this transaction into a transfer to this account. The changes stay pending until you save.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(MyButton, 'Apply').last);
    await tester.pumpAndSettle();
    expect(purchase.isTransfer, isTrue);
    expect(sale.isTransfer, isFalse);
  });

  testWidgets('while one row is being fixed, the card holds its Dismiss and fix-all buttons', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    final Category food = Data().categories.addNewCategory(name: 'Food', type: CategoryType.expense);
    createTestTransaction(checking, 'Grocer', category: food).fieldAmount.value.setAmount(-50);
    createTestTransaction(checking, 'Grocer').fieldAmount.value.setAmount(-40);
    createTestTransaction(checking, 'Grocer').fieldAmount.value.setAmount(-30);
    Data().updateAll();
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.categories, data: Data()));

    await tester.tap(find.text('Uncategorized transactions whose payee usually has this category'));
    await tester.pumpAndSettle();

    /// Returns whether the card's button captioned [caption] can be clicked.
    bool isEnabled(String caption) => tester.widget<MyButton>(find.widgetWithText(MyButton, caption)).onPressed != null;
    expect(isEnabled('Dismiss'), isTrue);

    await tester.tap(find.widgetWithText(MyButton, 'Apply').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(isEnabled('Dismiss'), isFalse);
    expect(isEnabled('Apply category'), isFalse);

    await tester.pumpAndSettle();
    expect(find.byType(SuggestionItemTile), findsOneWidget);
    expect(isEnabled('Dismiss'), isTrue);
    expect(isEnabled('Apply category'), isTrue);
  });

  testWidgets('moving a transaction to the account it is already in keeps its row', (WidgetTester tester) async {
    final Account house = createTestAccount('House')..fieldType.value = AccountType.asset;
    final Category salary = Data().categories.addNewCategory(name: 'Salary', type: CategoryType.income);
    final Category houseCategory = Data().categories.addNewCategory(name: 'House', type: CategoryType.expense);
    for (int month = 1; month <= 12; month++) {
      createTestTransaction(house, 'Employer', category: salary)
        ..fieldAmount.value.setAmount(1000)
        ..fieldDateTime.value = DateTime(2024, month);
    }
    final Transaction purchase = createTestTransaction(house, 'Notary', category: houseCategory)
      ..fieldAmount.value.setAmount(-300000);
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.assetsAndLoans, data: Data()),
    );

    await tester.tap(find.text('House'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Convert to transfer…'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MyDropdown<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('House').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Apply').last);
    await tester.pumpAndSettle();

    expect(purchase.isTransfer, isFalse);
    expect(tester.getSize(find.byType(SuggestionItemTile)).height, greaterThan(0));
    expect(tester.widget<MyButton>(find.widgetWithText(MyButton, 'Convert to transfer…')).onPressed, isNotNull);
  });

  testWidgets('two accounts of the same name each get their own transfer card', (WidgetTester tester) async {
    final Account savings = createTestAccount('Savings');
    for (final double amount in <double>[500, 700]) {
      final Account checking = createTestAccount();
      createTestTransaction(checking, 'Bank')
        ..fieldAmount.value.setAmount(-amount)
        ..fieldDateTime.value = DateTime(2024, 6, 3);
      createTestTransaction(savings, 'Bank')
        ..fieldAmount.value.setAmount(amount)
        ..fieldDateTime.value = DateTime(2024, 6, 4);
    }
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    expect(tester.takeException(), isNull);
    expect(find.byType(Card), findsNWidgets(2));
  });

  testWidgets('dismissing folds the card away before hiding the suggestion', (WidgetTester tester) async {
    addHousePurchaseAndSale();
    await pumpTestApp(
      tester,
      services,
      BookkeepingSuggestionsPanel(group: SuggestionGroup.assetsAndLoans, data: Data()),
    );

    await tester.tap(find.text('House'));
    await tester.pumpAndSettle();
    final double openHeight = tester.getSize(find.byType(Card)).height;
    await tester.tap(find.text('Dismiss'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.byType(Card), findsOneWidget);
    expect(
      tester.getSize(find.ancestor(of: find.byType(Card), matching: find.byType(SizeTransition)).first).height,
      lessThan(openHeight),
    );

    await tester.pumpAndSettle();
    expect(find.text('No suggestions: your bookkeeping looks tidy.'), findsOneWidget);
  });

  testWidgets('on a narrow card the rows are compact: the date joins the details and the fix is an icon button', (
    WidgetTester tester,
  ) async {
    addHousePurchaseAndSale();
    await pumpTestApp(
      tester,
      services,
      Center(
        child: SizedBox(
          width: 500,
          child: BookkeepingSuggestionsPanel(group: SuggestionGroup.assetsAndLoans, data: Data()),
        ),
      ),
    );

    await tester.tap(find.text('House'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MyButton, 'Convert to transfer…'), findsNothing);
    final Finder moveIcons = find.byWidgetPredicate(
      (Widget w) => w is MyIconButton && w.tooltip == 'Convert to transfer…',
    );
    expect(moveIcons, findsNWidgets(2));
    expect(find.textContaining(RegExp(r'^\d{4}-\d{2}-\d{2} · ')), findsNWidgets(2));
    // The columns still line up: the total over the amounts, the icon buttons one under the other
    final double totalRight = tester.getTopRight(find.text(r'$650,000.00')).dx;
    expect(tester.getTopRight(find.text(r'-$300,000.00')).dx, moreOrLessEquals(totalRight));
    expect(tester.getTopLeft(moveIcons.first).dx, moreOrLessEquals(tester.getTopLeft(moveIcons.last).dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a narrow card a long category name in the header gives way rather than overflow', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    final Category food = Data().categories.addNewCategory(
      name: 'Groceries and household supplies for the whole family',
      type: CategoryType.expense,
    );
    createTestTransaction(checking, 'Grocer', category: food).fieldAmount.value.setAmount(-50);
    createTestTransaction(checking, 'Grocer').fieldAmount.value.setAmount(-40);
    Data().updateAll();
    await pumpTestApp(
      tester,
      services,
      Center(
        child: SizedBox(
          width: 440,
          child: BookkeepingSuggestionsPanel(group: SuggestionGroup.categories, data: Data()),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Uncategorized transactions whose payee usually has this category'), findsOneWidget);
  });

  /// Records three monthly card bills from a checking account as transfers to [cards] (the first gets all three; a
  /// second, when given, two more), then adds this month's bill as an uncategorized payment, which it returns.
  Transaction addCardBills(List<Account> cards, Account checking) {
    // Open, as the app makes new accounts: a closed one is not offered
    for (final Account account in <Account>[checking, ...cards]) {
      account.isOpen = true;
    }
    for (int index = 0; index < cards.length; index++) {
      for (int month = 1; month <= 3 - index; month++) {
        final Transaction bill = createTestTransaction(checking, null, amount: -100, date: DateTime(2023, month, 5))
          ..fieldMemo.value = 'VISA CLASSIC BILL';
        Data().makeTransferLinkage(transactionSource: bill, destinationAccount: cards[index]);
      }
    }
    return createTestTransaction(checking, 'VISA CLASSIC BILL', amount: -100, date: DateTime(2024, 7, 5));
  }

  testWidgets('a payment that was always a transfer to one card moves there in one click', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    final Account card = createTestAccount('Card')..fieldType.value = AccountType.credit;
    final Transaction payment = addCardBills(<Account>[card], checking);
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    expect(find.text('Transactions that were transfers before'), findsOneWidget);
    await tester.tap(find.text('VISA CLASSIC BILL → Card'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No matching transaction in Card'), findsOneWidget);
    await tester.tap(find.widgetWithText(MyButton, 'Convert to transfer…'));
    await tester.pumpAndSettle();

    expect(find.byType(MyDropdown<int>), findsNothing);
    expect(payment.isTransfer, isTrue);
    expect(payment.relatedAccount, card);
  });

  for (final double width in <double>[500, 1000]) {
    testWidgets('a missed transfer filed in a category shows the one it will take, and converts, $width wide', (
      WidgetTester tester,
    ) async {
      final Account checking = createTestAccount();
      final Account card = createTestAccount('Card')..fieldType.value = AccountType.credit;
      final Transaction payment = addCardBills(<Account>[card], checking)
        ..fieldCategoryId.value = createTestCategory('Insurance').uniqueId;
      final Category savings = createTestCategory('Savings');
      for (final Transaction t in Data().transactions.iterableList().where((Transaction t) => t.isTransfer)) {
        t.fieldCategoryId.value = savings.uniqueId;
      }
      await pumpTestApp(
        tester,
        services,
        Center(
          child: SizedBox(
            width: width,
            child: BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()),
          ),
        ),
      );

      await tester.tap(find.text('VISA CLASSIC BILL → Card'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Insurance → Savings'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // An icon button on a narrow card, whose tooltip is the caption
      final Finder wideButton = find.widgetWithText(MyButton, 'Convert to transfer…');
      await tester.tap(
        wideButton.evaluate().isEmpty ? find.byTooltip('Convert to transfer…') : wideButton,
      );
      await tester.pumpAndSettle();
      expect(payment.relatedAccount, card);
      expect(payment.category, savings);
    });

    testWidgets('a missed transfer shows the transaction it will be linked to, $width wide', (
      WidgetTester tester,
    ) async {
      final Account checking = createTestAccount();
      final Account card = createTestAccount('Card')..fieldType.value = AccountType.credit;
      final Transaction payment = addCardBills(<Account>[card], checking);
      // Refunded the same day, so the payment and the card's row are not paired as an unlinked transfer
      createTestTransaction(checking, 'Refund', amount: 100, date: DateTime(2024, 7, 5));
      final Transaction received = createTestTransaction(
        card,
        'PAYMENT RECEIVED THANK YOU',
        amount: 100,
        date: DateTime(2024, 7, 5),
      );
      final int count = Data().transactions.iterableList().length;
      await pumpTestApp(
        tester,
        services,
        Center(
          child: SizedBox(
            width: width,
            child: BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()),
          ),
        ),
      );

      await tester.tap(find.text('VISA CLASSIC BILL → Card'));
      await tester.pumpAndSettle();
      expect(find.textContaining('PAYMENT RECEIVED THANK YOU'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.link), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        width < 720
            ? find.byWidgetPredicate((Widget w) => w is MyIconButton && w.tooltip == 'Convert to transfer…')
            : find.widgetWithText(MyButton, 'Convert to transfer…'),
      );
      await tester.pumpAndSettle();
      expect(payment.fieldTransfer.value, received.uniqueId);
      expect(Data().transactions.iterableList(), hasLength(count));
    });
  }

  testWidgets('a payment that went to two cards asks which one, offering only those cards', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    final Account first = createTestAccount('First card')..fieldType.value = AccountType.credit;
    final Account second = createTestAccount('Second card')..fieldType.value = AccountType.credit;
    createTestAccount('House').fieldType.value = AccountType.asset;
    final Transaction payment = addCardBills(<Account>[first, second], checking);
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    await tester.tap(find.text('VISA CLASSIC BILL → First card, Second card'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Convert to transfer…'));
    await tester.pumpAndSettle();
    // The most used card comes first and is picked
    expect(tester.widget<MyDropdown<int>>(find.byType(MyDropdown<int>)).value, first.uniqueId);
    await tester.tap(find.byType(MyDropdown<int>));
    await tester.pumpAndSettle();
    expect(find.text('House'), findsNothing);
    await tester.tap(find.text('Second card').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Apply').last);
    await tester.pumpAndSettle();

    expect(payment.relatedAccount, second);
  });

  testWidgets('on a narrow card a usual transfer shows its fix as an icon button, without overflow', (
    WidgetTester tester,
  ) async {
    final Account checking = createTestAccount();
    final Account first = createTestAccount('A card with a rather long name')..fieldType.value = AccountType.credit;
    final Account second = createTestAccount('Another card with a long name')..fieldType.value = AccountType.credit;
    addCardBills(<Account>[first, second], checking);
    await pumpTestApp(
      tester,
      services,
      Center(
        child: SizedBox(
          width: 500,
          child: BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()),
        ),
      ),
    );

    await tester.tap(find.textContaining('VISA CLASSIC BILL →'));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate((Widget w) => w is MyIconButton && w.tooltip == 'Convert to transfer…'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  /// Adds a card statement of 111.08 closed on July 30, a charge after it, and its autopay of August 2 recorded in
  /// checking as a regular transaction, which it returns.
  Transaction addMissedAutopay(Account card) {
    final Account checking = createTestAccount();
    createTestTransaction(card, 'Shop', amount: -100, date: DateTime(2019, 7, 28));
    createTestTransaction(card, 'Perfumery', amount: -11.08, date: DateTime(2019, 7, 30));
    createTestTransaction(card, 'Cafe', amount: -4.28, date: DateTime(2019, 7, 31));
    return createTestTransaction(checking, 'VISA CLASSIC BILL', amount: -111.08, date: DateTime(2019, 8, 2));
  }

  testWidgets('a missed card autopay is recorded on its card in one click', (WidgetTester tester) async {
    final Account card = createTestAccount('Bankinter card')..fieldType.value = AccountType.credit;
    final Transaction payment = addMissedAutopay(card);
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    expect(find.text('Card payments recorded as regular transactions'), findsOneWidget);
    await tester.tap(find.text('Bankinter card'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Record'));
    await tester.pumpAndSettle();

    expect(find.byType(MyDropdown<int>), findsNothing);
    expect(payment.relatedAccount, card);
  });

  testWidgets('recording all the payments of a card asks first', (WidgetTester tester) async {
    final Account card = createTestAccount('Bankinter card')..fieldType.value = AccountType.credit;
    final Transaction payment = addMissedAutopay(card);
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    await tester.tap(find.text('Bankinter card'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Record as card payments'));
    await tester.pumpAndSettle();
    expect(payment.isTransfer, isFalse);
    await tester.tap(find.widgetWithText(MyButton, 'Record as card payments').last);
    await tester.pumpAndSettle();

    expect(payment.relatedAccount, card);
  });

  testWidgets('on a narrow card a missed card payment shows its fix as an icon button, without overflow', (
    WidgetTester tester,
  ) async {
    final Account card = createTestAccount('A card with a rather long name')..fieldType.value = AccountType.credit;
    addMissedAutopay(card);
    await pumpTestApp(
      tester,
      services,
      Center(
        child: SizedBox(
          width: 500,
          child: BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()),
        ),
      ),
    );

    await tester.tap(find.text('A card with a rather long name'));
    await tester.pumpAndSettle();

    expect(find.byWidgetPredicate((Widget w) => w is MyIconButton && w.tooltip == 'Record'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  /// Adds a bill paid to each of two cards every month of early 2024, then the two bills of October recorded both to
  /// JP's card, of which the one that does not pay its statement is returned.
  Transaction addMisdirectedBill(Account nancy, Account jp) {
    final Account checking = createTestAccount();

    /// Records a bill of [amount] paid to [card] on [date] as a transfer.
    Transaction bill(Account card, double amount, DateTime date) {
      final Transaction payment = createTestTransaction(checking, '', amount: amount, date: date)
        ..fieldMemo.value = 'VISA CLASSIC BILL';
      Data().makeTransferLinkage(transactionSource: payment, destinationAccount: card);
      return payment;
    }

    for (int month = 1; month <= 3; month++) {
      bill(nancy, -100, DateTime(2024, month, 5));
      bill(jp, -200, DateTime(2024, month, 5));
    }
    createTestTransaction(jp, 'Shop', amount: -723.26, date: DateTime(2024, 9, 10));
    bill(jp, -723.26, DateTime(2024, 10, 31));
    final Transaction stray = bill(jp, -2854.25, DateTime(2024, 10, 31));
    Data().updateAll();
    return stray;
  }

  testWidgets('a bill recorded to the wrong card goes to the other card in one click, wide and narrow', (
    WidgetTester tester,
  ) async {
    final Account nancy = createTestAccount('Nancy card')..fieldType.value = AccountType.credit;
    final Account jp = createTestAccount('JP card')..fieldType.value = AccountType.credit;
    final Transaction stray = addMisdirectedBill(nancy, jp);
    await pumpTestApp(
      tester,
      services,
      Center(
        child: SizedBox(
          width: 500,
          child: BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()),
        ),
      ),
    );

    expect(find.text('Card paid twice on the same day'), findsOneWidget);
    await tester.tap(find.text('VISA CLASSIC BILL: JP card → Nancy card'));
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((Widget w) => w is MyIconButton && w.tooltip == 'Change account'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The row shows both payments of the day: the one that stays and the one that moves, and where
    expect(find.text('Two payments to JP card'), findsOneWidget);
    expect(find.text(r'-$723.26 matches its charges: stays'), findsOneWidget);
    expect(find.text(r'-$2,854.25 matches none of its charges: belongs to Nancy card'), findsOneWidget);
    expect(find.textContaining('JP card received two VISA CLASSIC BILL payments while Nancy card'), findsOneWidget);

    // Copied as text, the row keeps both payments
    final List<String> copied = recordClipboard(tester);
    await tester.ensureVisible(find.byTooltip('Copy to clipboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Copy to clipboard'));
    await tester.pumpAndSettle();
    expect(copied.single, startsWith('VISA CLASSIC BILL: JP card → Nancy card (1) · '));
    expect(
      copied.single,
      endsWith(
        '\n  -\$723.26 matches its charges: stays'
        '\n  -\$2,854.25 matches none of its charges: belongs to Nancy card',
      ),
    );
    await dismissSnackBars(tester);

    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));
    await tester.tap(find.text('VISA CLASSIC BILL: JP card → Nancy card'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Change account'));
    await tester.pumpAndSettle();

    expect(stray.relatedAccount, nancy);
    expect(find.text('Card paid twice on the same day'), findsNothing);
  });

  testWidgets('changing all the misdirected bills to the right card asks first', (WidgetTester tester) async {
    final Account nancy = createTestAccount('Nancy card')..fieldType.value = AccountType.credit;
    final Account jp = createTestAccount('JP card')..fieldType.value = AccountType.credit;
    final Transaction stray = addMisdirectedBill(nancy, jp);
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    await tester.tap(find.text('VISA CLASSIC BILL: JP card → Nancy card'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, 'Change to the right account'));
    await tester.pumpAndSettle();
    expect(stray.relatedAccount, jp);
    await tester.tap(find.widgetWithText(MyButton, 'Change to the right account').last);
    await tester.pumpAndSettle();

    expect(stray.relatedAccount, nancy);
  });

  testWidgets('two accounts each paying a bill to the wrong card get a card each', (WidgetTester tester) async {
    final Account nancy = createTestAccount('Nancy card')..fieldType.value = AccountType.credit;
    final Account jp = createTestAccount('JP card')..fieldType.value = AccountType.credit;
    createTestTransaction(jp, 'Shop', amount: -723.26, date: DateTime(2024, 9, 10));
    createTestTransaction(jp, 'Cafe', amount: -100, date: DateTime(2024, 9, 12));
    // Each account pays one of JP's statements, then a second bill that pays none, the same day
    for (final (String name, double paid, double stray) payer in <(String, double, double)>[
      ('Checking', -723.26, -2854.25),
      ('Savings', -823.26, -999),
    ]) {
      final Account from = createTestAccount(payer.$1);

      /// Records a bill of [amount] paid from [from] to [card] on [date] as a transfer.
      void bill(Account card, double amount, DateTime date) {
        final Transaction payment = createTestTransaction(from, '', amount: amount, date: date)
          ..fieldMemo.value = 'VISA CLASSIC BILL';
        Data().makeTransferLinkage(transactionSource: payment, destinationAccount: card);
      }

      for (int month = 1; month <= 3; month++) {
        bill(nancy, -100, DateTime(2024, month, 5));
        bill(jp, -200, DateTime(2024, month, 5));
      }
      bill(jp, payer.$2, DateTime(2024, 10, 31));
      bill(jp, payer.$3, DateTime(2024, 10, 31));
    }
    Data().updateAll();
    await pumpTestApp(tester, services, BookkeepingSuggestionsPanel(group: SuggestionGroup.transfers, data: Data()));

    expect(find.text('VISA CLASSIC BILL: JP card → Nancy card'), findsNWidgets(2));
    // Cards of one title keep their own state, so each has its own key
    final Set<Key?> keys = tester
        .widgetList<BookkeepingSuggestionCard>(find.byType(BookkeepingSuggestionCard))
        .map((BookkeepingSuggestionCard card) => card.key)
        .toSet();
    expect(keys, hasLength(2));
  });
}
