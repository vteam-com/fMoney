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

  group('projectedIncome', () {
    test('follows the trend in date order, whatever order the transactions come in', () {
      // Income doubles from January-February to March-April; the transactions are stored out of date order.
      final List<Transaction> transactions = <Transaction>[
        add(salary, 200, DateTime(2025, 3, 1)),
        add(salary, 200, DateTime(2025, 4, 1)),
        add(salary, 100, DateTime(2025, 1, 1)),
        add(salary, 100, DateTime(2025, 2, 1)),
      ];

      // Average 150, trend +100%.
      expect(BudgetAnalyzer(transactions).calculateMonthlyBudget().projectedIncome, closeTo(300, 1e-9));
    });

    test('leaves the incomplete current month out of the average and the trend', () {
      final DateTime now = DateTime.now();
      final List<Transaction> transactions = <Transaction>[
        add(salary, 100, DateTime(now.year, now.month - 3, 1)),
        add(salary, 100, DateTime(now.year, now.month - 2, 1)),
        add(salary, 100, DateTime(now.year, now.month - 1, 1)),
        add(salary, 10, DateTime(now.year, now.month, 1)),
      ];

      // Average 100 and a flat trend over the three complete months.
      expect(BudgetAnalyzer(transactions).calculateMonthlyBudget().projectedIncome, closeTo(100, 1e-9));
    });

    test('uses the current month when it is the only one', () {
      final DateTime now = DateTime.now();
      final List<Transaction> transactions = <Transaction>[add(salary, 10, DateTime(now.year, now.month, 1))];

      expect(BudgetAnalyzer(transactions).calculateMonthlyBudget().projectedIncome, closeTo(10, 1e-9));
    });
  });
}
