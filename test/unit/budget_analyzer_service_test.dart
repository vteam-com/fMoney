import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/budget_analyzer_service.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account bank;
  late Category salary;
  late Category groceries;

  setUp(() {
    resetTestData();
    bank = createTestAccount('Bank');
    salary = createAiTestCategory('Salary', CategoryType.income);
    groceries = createAiTestCategory('Groceries');
  });

  /// Adds a transaction of [amount] in [category] on [date].
  Transaction add(Category category, double amount, DateTime date) =>
      createAiTestTransaction(bank, payee: category.name, amount: amount, date: date, category: category);

  group('savingsRate', () {
    test('is the share of income left after expenses, which are stored as negative amounts', () {
      final List<Transaction> transactions = <Transaction>[
        add(salary, 5000, DateTime(2026, 3, 1)),
        add(groceries, -3000, DateTime(2026, 3, 15)),
      ];

      expect(BudgetAnalyzer(transactions).calculateMonthlyBudget().savingsRate, closeTo(0.4, 1e-9));
    });

    test('is negative when expenses exceed income', () {
      final List<Transaction> transactions = <Transaction>[
        add(salary, 2000, DateTime(2026, 3, 1)),
        add(groceries, -3000, DateTime(2026, 3, 15)),
      ];

      expect(BudgetAnalyzer(transactions).calculateMonthlyBudget().savingsRate, closeTo(-0.5, 1e-9));
    });
  });
}
