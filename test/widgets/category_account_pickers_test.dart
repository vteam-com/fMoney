import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/presentation/dialogs/pick_category_dialog.dart';
import 'package:money/shared/presentation/entity_widgets/account_widgets_helper.dart';
import 'package:money/shared/presentation/entity_widgets/category_widgets_helper.dart';
import 'package:money/shared/presentation/entity_widgets/event_widgets_helper.dart';
import 'package:money/shared/presentation/entity_widgets/transaction_split_widgets_helper.dart';
import 'package:money/shared/presentation/entity_widgets/transaction_widgets_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// Width of a phone screen.
const double _narrowWidth = 360;

/// The window widths every dialog is checked at.
const List<double> _widths = <double>[1100, _narrowWidth];

void main() {
  late AppServices services;
  late Category food;
  late Category rent;

  setUp(() {
    resetTestData();
    services = createTestServices();
    food = createTestCategory('Food');
    rent = createTestCategory('Rent');
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps [editor] in the test app.
  Future<void> pumpEditor(WidgetTester tester, Widget editor) => pumpTestApp(tester, services, editor);

  /// Types [text] in the only text box shown.
  Future<void> typeText(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(CupertinoTextField).last, text);
    await tester.pumpAndSettle();
  }

  /// Returns the text the only text box shows.
  String shownText(WidgetTester tester) =>
      tester.widget<CupertinoTextField>(find.byType(CupertinoTextField)).controller!.text;

  group('pickerCategoryOf', () {
    testWidgets('starts on the selected category and reports the category typed, null for an unknown name', (
      WidgetTester tester,
    ) async {
      final List<Category?> picked = <Category?>[];
      await pumpEditor(tester, pickerCategoryOf(data: Data(), selected: food, onSelected: picked.add));
      expect(shownText(tester), 'Food');

      await typeText(tester, 'Rent');
      await typeText(tester, 'Nothing');
      expect(picked, <Category?>[rent, null]);
    });
  });

  group('pickerAccountOf', () {
    testWidgets('starts on the selected account and reports the account typed, null for an unknown name', (
      WidgetTester tester,
    ) async {
      final Account checking = createTestAccount();
      final Account savings = createTestAccount('Savings');
      final List<Account?> picked = <Account?>[];
      await pumpEditor(tester, pickerAccountOf(data: Data(), selected: checking, onSelected: picked.add));
      expect(shownText(tester), 'Checking');

      await typeText(tester, 'Savings');
      await typeText(tester, 'Nothing');
      expect(picked, <Account?>[savings, null]);
    });
  });

  testWidgets('the event category editor sets a known category only', (WidgetTester tester) async {
    final Event event = Event(
      id: -1,
      name: 'Trip',
      categoryId: food.uniqueId,
      dateBegin: null,
      dateEnd: null,
      people: '',
      memo: '',
      data: Data(),
    );
    final List<bool> edits = <bool>[];
    await pumpEditor(tester, buildEventFieldEditWidget(event, event.fieldCategoryId, edits.add)!);
    expect(shownText(tester), 'Food');

    await typeText(tester, 'Nothing');
    expect(event.fieldCategoryId.value, food.uniqueId);
    await typeText(tester, 'Rent');
    expect(event.fieldCategoryId.value, rent.uniqueId);
    expect(edits, <bool>[true]);
  });

  testWidgets('the split category editor sets a known category only', (WidgetTester tester) async {
    final TransactionSplit split = TransactionSplit(
      id: -1,
      transactionId: -1,
      categoryId: food.uniqueId,
      payeeId: -1,
      amount: 0,
      transferId: -1,
      memo: '',
      flags: 0,
      budgetBalanceDate: null,
      data: Data(),
    );
    final List<bool> edits = <bool>[];
    await pumpEditor(tester, buildTransactionSplitFieldEditWidget(split, split.fieldCategoryId, edits.add)!);

    await typeText(tester, 'Nothing');
    expect(split.fieldCategoryId.value, food.uniqueId);
    await typeText(tester, 'Rent');
    expect(split.fieldCategoryId.value, rent.uniqueId);
    expect(edits, <bool>[true]);
  });

  testWidgets('the transaction category editor changes the category and drops the pending suggestion', (
    WidgetTester tester,
  ) async {
    final Transaction transaction = createTestTransaction(createTestAccount(), 'Grocer', category: food);
    transaction.possibleMatchingCategoryId = food.uniqueId;
    final List<bool> edits = <bool>[];
    await pumpEditor(tester, buildTransactionFieldEditWidget(transaction, transaction.fieldCategoryId, edits.add)!);

    await typeText(tester, 'Nothing');
    expect(transaction.fieldCategoryId.value, food.uniqueId);
    await typeText(tester, 'Rent');
    expect(transaction.fieldCategoryId.value, rent.uniqueId);
    expect(transaction.possibleMatchingCategoryId, -1);
    expect(edits, <bool>[true]);
  });

  group('showPickCategoryDialog', () {
    /// Opens the dialog over [initial] at [width], with [question] and the chosen category shown, and returns the
    /// future of its answer.
    Future<Future<Category?>> open(WidgetTester tester, double width, {Category? initial}) async {
      late Future<Category?> answer;
      await pumpDialogOpener(
        tester,
        (BuildContext context) => answer = showPickCategoryDialog(
          context,
          title: 'Pick',
          data: Data(),
          question: 'Which one?',
          initial: initial,
          suggestions: <String>['Rent'],
          showChosen: true,
        ),
        size: Size(width, testWindowSize.height),
      );
      return answer;
    }

    for (final double width in _widths) {
      testWidgets('shows the question, suggestions and the chosen category at $width wide', (
        WidgetTester tester,
      ) async {
        final Future<Category?> answer = await open(tester, width, initial: food);
        expect(find.text('Which one?'), findsOneWidget);
        expect(find.widgetWithText(MyButton, 'Rent'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.widgetWithText(MyButton, 'Rent'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<CupertinoTextField>(find.byType(CupertinoTextField).last).controller!.text,
          'Rent',
          reason: 'a tapped suggestion shows in the picker',
        );
        await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
        await tester.pumpAndSettle();
        expect(await answer, rent);
      });
    }

    testWidgets('an unknown name shows "?" and applies nothing', (WidgetTester tester) async {
      final Future<Category?> answer = await open(tester, 1100);
      await typeText(tester, 'Nothing');
      expect(find.text('?'), findsOneWidget);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
      await tester.pumpAndSettle();
      expect(await answer, isNull);
    });

    testWidgets('Cancel answers null', (WidgetTester tester) async {
      final Future<Category?> answer = await open(tester, 1100, initial: food);
      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
      await tester.pumpAndSettle();
      expect(await answer, isNull);
    });
  });
}
