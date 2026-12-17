import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/models/stock_cumulative_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/investment_operations_interface.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';

/// Represents investments.
class Investments extends MoneyObjects<Investment> {
  /// Creates the collection of the Investments table.
  Investments() : super(tableName: SharedStrings.tableInvestments, displayNameKey: AppTranslationKeys.investments);

  @override
  Investment instanceFromJson(MyJson json) {
    return Investment.fromJson(json, data);
  }

  @override
  void onAllDataLoaded() {
    for (final Investment investment in iterableList()) {
      // hydrate the transaction instance associated to the investments
      investment.transactionInstance = data.getTransaction(investment.uniqueId);

      investment.applySplits();
    }
  }

  /// Sorts [investments] by date then trade type, and sets each one's holding to the running
  /// split-adjusted share count; returns the final count. Pass the trades of a single position.
  static double applyHoldingSharesAdjustedForSplits(
    List<Investment> investments,
  ) {
    sortByDateAndInvestmentType(investments);
    double runningShares = 0;

    for (final Investment investment in investments) {
      runningShares += investment.effectiveUnitsAdjusted;
      investment.fieldHoldingShares.value = runningShares;
    }

    return runningShares;
  }

  /// Sets each of [investments]' holding to the running share count of its own position
  /// (same security in the same account), so trades of other securities or accounts don't add up.
  static void applyHoldingSharesPerPosition(Iterable<Investment> investments) {
    groupBy(
      investments,
      (Investment investment) => (investment.fieldSecurity.value, investment.transactionInstance?.fieldAccountId.value),
    ).values.forEach(applyHoldingSharesAdjustedForSplits);
  }

  /// Returns all investments for a given security ID.
  static List<Investment> getInvestmentsForThisSecurity(int securityId, InvestmentOperations<Investment> data) {
    return data.getInvestments().where((Investment item) => item.fieldSecurity.value == securityId).toList();
  }

  /// Sorts [investments] oldest first, then by trade type, then by id so equal trades keep a stable order.
  static void sortByDateAndInvestmentType(List<Investment> investments) =>
      MoneyObjects.sortListFallbackOnIdForTieBreaker(investments, Investment.sortByDateAndInvestmentType, true);

  /// Computes cumulative shares, profit, and dividends for investments.
  static StockCumulative getSharesAndProfit(List<Investment> investments) {
    sortByDateAndInvestmentType(investments);

    final StockCumulative cumulative = StockCumulative();

    for (final Investment investment in investments) {
      cumulative.dateRange.inflate(investment.date);
      cumulative.quantity += investment.effectiveUnitsAdjusted;
      cumulative.amount += investment.activityAmount;

      if (investment.actionType == InvestmentType.dividend) {
        final double amount = investment.activityDividend;
        cumulative.dividends.add(Dividend(investment.date, amount));
        cumulative.dividendsSum += amount;
      }
    }
    return cumulative;
  }
}
