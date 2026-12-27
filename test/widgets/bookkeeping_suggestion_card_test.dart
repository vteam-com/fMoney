import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/suggestion_group_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestions_panel.dart';
import 'package:money/views/home/ai/suggestions/suggestion_item_tile_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// Text the panel shows when it has nothing to suggest.
const String _tidy = 'No suggestions: your bookkeeping looks tidy.';

/// Width of a narrow card, which lays out its rows compactly (the existing narrow card tests use it too).
const double _narrowWidth = 440;

void main() {
  late AppServices services;
  late Account checking;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    resetTestData();
    services = createTestServices();
    await services.preferenceController.init();
    BookkeepingAdvisor.instance.reset();
    checking = createTestAccount();
  });

  tearDown(() => disposeTestServices(services));

  /// Adds a transfer on the checking account whose other half does not exist, for [amount].
  Transaction addDanglingTransfer(double amount) => createTestTransaction(checking, 'Bank')
    ..fieldAmount.value.setAmount(amount)
    ..fieldTransfer.value = 9999;

  /// Pumps the suggestions of [group], in a panel [width] wide when given.
  Future<void> pumpPanel(WidgetTester tester, SuggestionGroup group, {double? width}) async {
    await pumpTestApp(
      tester,
      services,
      width == null
          ? BookkeepingSuggestionsPanel(group: group, data: Data())
          : Center(
              child: SizedBox(
                width: width,
                child: BookkeepingSuggestionsPanel(group: group, data: Data()),
              ),
            ),
    );
  }

  /// Opens the card whose summary is the translation of [summaryKey].
  Future<void> openCard(WidgetTester tester, String summaryKey) async {
    await tester.tap(find.text(AppL10n.tr(summaryKey)));
    await tester.pumpAndSettle();
  }

  /// Fixes all the items of the open card with its button captioned by the translation of [fixKey], confirming it.
  Future<void> fixAllAndConfirm(WidgetTester tester, String fixKey) async {
    await tester.tap(find.widgetWithText(CupertinoButton, AppL10n.tr(fixKey)));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MyButton, AppL10n.tr(fixKey)).last);
    await tester.pumpAndSettle();
  }

  /// Copies the open card with its button and returns the text.
  Future<String> copyCard(WidgetTester tester) async {
    final List<String> copied = recordClipboard(tester);
    final Finder button = find.byTooltip(AppL10n.tr(AppTranslationKeys.copyToClipboard));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    await dismissSnackBars(tester);
    return copied.single;
  }

  testWidgets('a card with more than twenty items lists twenty and says how many more there are', (
    WidgetTester tester,
  ) async {
    final Category food = Data().categories.addNewCategory(name: 'Food', type: CategoryType.expense);
    createTestTransaction(checking, 'Grocer', category: food).fieldAmount.value.setAmount(-50);
    for (int i = 0; i < 22; i++) {
      createTestTransaction(checking, 'Grocer').fieldAmount.value.setAmount(-1.0 - i);
    }
    Data().updateAll();
    await pumpPanel(tester, SuggestionGroup.categories);

    await openCard(tester, AppTranslationKeys.assistantUncategorizedSummary);

    expect(find.byType(SuggestionItemTile, skipOffstage: false), findsNWidgets(20));
    expect(find.text('And 2 more', skipOffstage: false), findsOneWidget);

    // The copy has them all, under what the card says
    final List<String> lines = (await copyCard(tester)).split('\n');
    expect(lines.first, r'Food (22) · $253.00');
    expect(lines[1], AppL10n.tr(AppTranslationKeys.assistantUncategorizedSummary));
    expect(lines[2], AppL10n.tr(AppTranslationKeys.assistantUncategorizedExplanation));
    expect(lines.where((String line) => line.startsWith('- ')), hasLength(22));
    expect(lines.last, allOf(contains('Grocer'), contains(checking.fieldName.value), contains(r'-$')));
  });

  testWidgets('categories named with their full path are attached to their parent, after confirmation', (
    WidgetTester tester,
  ) async {
    final Category bills = createTestCategory('House:Bills');
    createTestTransaction(checking, 'Utility', category: bills).fieldAmount.value.setAmount(-80);
    await pumpPanel(tester, SuggestionGroup.categories);

    await openCard(tester, AppTranslationKeys.assistantParentlessCategorySummary);
    await fixAllAndConfirm(tester, AppTranslationKeys.assistantAttachToParent);

    expect(bills.parentCategory?.fieldName.value, 'House');
    expect(find.text(_tidy), findsOneWidget);
  });

  testWidgets('one category row is attached to its parent on its own, and clicking a row shows the category', (
    WidgetTester tester,
  ) async {
    final Category bills = createTestCategory('House:Bills');
    final Category fuel = createTestCategory('Car:Fuel');
    await pumpPanel(tester, SuggestionGroup.categories);
    await openCard(tester, AppTranslationKeys.assistantParentlessCategorySummary);

    // The rows are sorted by name: Car:Fuel comes first
    await tester.tap(find.widgetWithText(MyButton, AppL10n.tr(AppTranslationKeys.assistantAttachOne)).first);
    await tester.pumpAndSettle();
    expect(fuel.parentCategory?.fieldName.value, 'Car');
    expect(bills.parentCategory, isNull);

    await tester.tap(find.byType(ListTile).last);
    await tester.pumpAndSettle();
    expect(services.navigationController.currentView, ViewId.viewCategories);
  });

  testWidgets('transfers missing their other half all become regular transactions, after confirmation', (
    WidgetTester tester,
  ) async {
    final Transaction first = addDanglingTransfer(-75);
    final Transaction second = addDanglingTransfer(-25);
    await pumpPanel(tester, SuggestionGroup.transfers);

    await openCard(tester, AppTranslationKeys.assistantDanglingTransferSummary);
    await fixAllAndConfirm(tester, AppTranslationKeys.assistantMakeRegular);

    expect(first.isTransfer, isFalse);
    expect(second.isTransfer, isFalse);
    expect(first.fieldAmount.value.asDouble(), -75);
    expect(find.text(_tidy), findsOneWidget);
  });

  testWidgets('one broken transfer becomes regular on its own, and clicking a row shows the transaction', (
    WidgetTester tester,
  ) async {
    final Transaction first = addDanglingTransfer(-75);
    final Transaction second = addDanglingTransfer(-25);
    await pumpPanel(tester, SuggestionGroup.transfers);
    await openCard(tester, AppTranslationKeys.assistantDanglingTransferSummary);

    await tester.tap(find.widgetWithText(MyButton, AppL10n.tr(AppTranslationKeys.assistantMakeRegularOne)).first);
    await tester.pumpAndSettle();
    expect(<bool>[first.isTransfer, second.isTransfer].where((bool isTransfer) => isTransfer), hasLength(1));
    expect(find.byType(SuggestionItemTile), findsOneWidget);

    await tester.tap(find.byType(ListTile).last);
    await tester.pumpAndSettle();
    expect(services.navigationController.currentView, ViewId.viewTransactions);
  });

  testWidgets('a card whose findings change while it folds away comes back in full with the new findings', (
    WidgetTester tester,
  ) async {
    addDanglingTransfer(-75);
    await pumpPanel(tester, SuggestionGroup.transfers);
    await openCard(tester, AppTranslationKeys.assistantDanglingTransferSummary);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.assistantDismiss)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Another broken transfer arrives mid-animation: the card now stands for both
    final Transaction arrived = addDanglingTransfer(-30);
    Data().notifyMutationChanged(mutation: MutationType.inserted, moneyObject: arrived, recalculateBalances: false);
    await tester.pumpAndSettle();

    expect(find.byType(SuggestionItemTile), findsNWidgets(2));
    expect(find.text(_tidy), findsNothing);
  });

  testWidgets('a card of categories is copied with the suggested type of each', (WidgetTester tester) async {
    final Category misc = Data().categories.addNewCategory(name: 'Misc', type: CategoryType.none);
    createTestTransaction(checking, 'Shop', category: misc).fieldAmount.value.setAmount(-20);
    await pumpPanel(tester, SuggestionGroup.categories);
    await openCard(tester, AppTranslationKeys.assistantUntypedCategorySummary);

    expect((await copyCard(tester)).split('\n').last, '- Misc → Expense · 1 transactions');
  });

  testWidgets('a card of transfer pairs is copied with both sides of each', (WidgetTester tester) async {
    final Account savings = createTestAccount('Savings');
    createTestTransaction(checking, 'Bank', amount: -500, date: DateTime(2024, 6, 3));
    createTestTransaction(savings, 'Bank', amount: 500, date: DateTime(2024, 6, 4));
    await pumpPanel(tester, SuggestionGroup.transfers);
    await openCard(tester, AppTranslationKeys.assistantUnlinkedTransferSummary);

    final List<String> lines = (await copyCard(tester)).split('\n');
    final String from = checking.fieldName.value;
    expect(lines.first, startsWith('$from → Savings (1) · '));
    expect(
      lines.last,
      '- 2024-06-03 · Bank · $from · -\$500.00 → 2024-06-04 · Bank · Savings · \$500.00',
    );
  });

  testWidgets('the category and transfer cards fit a narrow panel', (WidgetTester tester) async {
    createTestCategory('House:Bills');
    addDanglingTransfer(-75);
    for (final SuggestionGroup group in <SuggestionGroup>[SuggestionGroup.categories, SuggestionGroup.transfers]) {
      await pumpPanel(tester, group, width: _narrowWidth);
      await tester.tap(find.byType(ListTile).first);
      await tester.pumpAndSettle();

      expect(find.byType(SuggestionItemTile), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
