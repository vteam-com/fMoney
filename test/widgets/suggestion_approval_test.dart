import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/shared/presentation/widgets/suggestion_approval_widget.dart';
import 'package:money/views/home/transactions/transactions_view.dart';
import 'package:money/widgets/pickers/token_text_widget.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;
  late Account checking;
  late Category food;

  setUp(() {
    resetTestData();
    services = createTestServices();
    checking = createTestAccount();
    food = Data().categories.addNewCategory(name: 'Food');
  });

  tearDown(() => disposeTestServices(services));

  /// The thumbs-up button that approves the suggested category.
  Finder approveButton() => find.byTooltip(AppL10n.tr(AppTranslationKeys.approveCategory));

  /// The button that opens the list of categories.
  Finder chooseButton() => find.byTooltip(AppL10n.tr(AppTranslationKeys.selectCategory));

  testWidgets('approving the suggested category fades the cell out, then gives the transaction that category', (
    WidgetTester tester,
  ) async {
    // The payee usually goes in Food: its uncategorized transaction gets Food as a suggestion
    createTestTransaction(checking, 'Grocer', category: food);
    final Transaction uncategorized = createTestTransaction(checking, 'Grocer');
    Data().updateAll();
    expect(uncategorized.possibleMatchingCategoryId, food.uniqueId);
    await pumpTestApp(tester, services, const ViewTransactions());

    await tester.tap(approveButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    // Faded out: the cell shows it is working, and the category comes a moment later
    expect(find.byType(WorkingIndicator), findsOneWidget);
    expect(uncategorized.fieldCategoryId.value, -1);

    await tester.pumpAndSettle(const Duration(milliseconds: 20));
    expect(uncategorized.fieldCategoryId.value, food.uniqueId);
  });

  testWidgets('choosing a category from the list gives it to the uncategorized transaction', (
    WidgetTester tester,
  ) async {
    final Transaction uncategorized = createTestTransaction(checking, 'Shop');
    await pumpTestApp(tester, services, const ViewTransactions());
    expect(approveButton(), findsNothing, reason: 'nothing to suggest for a payee without history');

    await tester.tap(chooseButton());
    await tester.pumpAndSettle();
    await tester.tap(find.byWidgetPredicate((Widget w) => w is TokenText && w.text == 'Food').last);
    await tester.pumpAndSettle();

    expect(uncategorized.fieldCategoryId.value, food.uniqueId);
  });

  testWidgets('the approve and choose buttons fit a narrow category cell', (WidgetTester tester) async {
    for (final double width in <double>[300, 120]) {
      await pumpTestApp(
        tester,
        services,
        Center(
          child: SizedBox(
            width: width,
            child: SuggestionApproval(
              onApproved: () {},
              onChooseCategory: (BuildContext _) {},
              isSplit: false,
              transactionString: '',
              splits: const <TransactionSplit>[],
              uniqueId: 1,
              totalAmount: 0,
              child: const Text('Food'),
            ),
          ),
        ),
      );

      expect(approveButton(), findsOneWidget);
      expect(chooseButton(), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
