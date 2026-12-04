import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestions_panel.dart';
import 'package:money/views/home/ai/suggestions/suggestions_badge_widget.dart';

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
    await pumpTestApp(tester, services, const BookkeepingSuggestionsPanel());

    expect(find.text('No suggestions: your bookkeeping looks tidy.'), findsOneWidget);
  });

  testWidgets('the panel lists a suggestion with its transactions, and dismissing hides it', (
    WidgetTester tester,
  ) async {
    addHousePurchaseAndSale();
    await pumpTestApp(tester, services, const BookkeepingSuggestionsPanel());

    final Finder title = find.text('House: 2 large amounts look like buying, selling or borrowing');
    expect(title, findsOneWidget);
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.text('Notary'), findsOneWidget);
    expect(find.text('Move to an account…'), findsOneWidget);

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text('No suggestions: your bookkeeping looks tidy.'), findsOneWidget);
  });

  testWidgets('the badge counts the suggestions waiting', (WidgetTester tester) async {
    addHousePurchaseAndSale();
    await pumpTestApp(tester, services, const SuggestionsBadge(child: Icon(Icons.chat)));

    expect(find.text('1'), findsOneWidget);
  });
}
