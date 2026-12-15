import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/loan_payment_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/stock_split_entity.dart';
import 'package:money/shared/simulation/data_simulator_callbacks_helper.dart';
import 'package:money/shared/simulation/data_simulator_constants.dart';
import 'package:money/shared/simulation/data_simulator_utils.dart' as simulator_utils;

/// Callback for creating an investment transaction entry.
typedef AddInvestmentCallback = void Function(
  Account account,
  String dateAsString,
  int stockId,
  InvestmentType activity,
  double quantity,
  double tradePrice,
);

/// Generates investment, stock, and loan domain data.
class DataSimulatorInvestmentsDomain {
  /// Creates the domain generator.
  DataSimulatorInvestmentsDomain({
    required this.idStockApple,
    required this.idStockFord,
    required this.accountForInvestments,
    required this.accountBankCanada,
    required this.accountStartupLoan,
    required this.categoryInvestmentTrades,
  });

  final int idStockApple;
  final int idStockFord;
  final Account accountForInvestments;
  final Account accountBankCanada;
  final Account accountStartupLoan;
  final Category categoryInvestmentTrades;

  /// Generates sample stock data.
  void generateStocks() {
    Data().securities.appendMoneyObject(
      Security(
        id: idStockApple,
        name: 'Apple Inc',
        symbol: SharedSimulationStrings.simStockSymbolAapl,
        price: DataSimulatorConstants.appleStockPrice,
        lastPrice: DataSimulatorConstants.appleStockLastPrice,
        cuspid: '',
        securityType: SecurityType.equity.index,
        taxable: DataSimulatorConstants.taxableFalse,
        priceDate: DateTime(
          DataSimulatorConstants.appleStockPriceYear,
          DataSimulatorConstants.appleStockPriceMonth,
          DataSimulatorConstants.appleStockPriceDay,
        ),
      ),
    );
    Data().securities.appendMoneyObject(
      Security(
        id: idStockFord,
        name: 'Ford',
        symbol: SharedSimulationStrings.simStockSymbolF,
        price: DataSimulatorConstants.fordStockPrice,
        lastPrice: DataSimulatorConstants.fordStockLastPrice,
        cuspid: '',
        securityType: SecurityType.equity.index,
        taxable: DataSimulatorConstants.taxableFalse,
        priceDate: DateTime(
          DataSimulatorConstants.fordStockPriceYear,
          DataSimulatorConstants.fordStockPriceMonth,
          DataSimulatorConstants.fordStockPriceDay,
        ),
      ),
    );

    Data().stockSplits.appendNewMoneyObject(
      StockSplit.fromJson(<String, dynamic>{
        'Date': '2005-05-05',
        'Security': idStockApple,
        'Numerator': DataSimulatorConstants.stockSplitNumerator,
        'Denominator': DataSimulatorConstants.stockSplitDenominator,
      }, Data()),
    );
  }

  /// Generates sample investment buy/sell/dividend activity.
  void generateInvestments({
    required AddInvestmentCallback addInvestment,
  }) {
    generateStocks();

    addInvestment(
      accountForInvestments,
      '2010-06-20',
      idStockApple,
      InvestmentType.buy,
      DataSimulatorConstants.appleTradeQuantity,
      DataSimulatorConstants.appleBuyPriceFirst,
    );
    addInvestment(
      accountForInvestments,
      '2000-07-21',
      idStockApple,
      InvestmentType.sell,
      DataSimulatorConstants.appleTradeQuantity,
      DataSimulatorConstants.appleSellPrice,
    );
    addInvestment(
      accountForInvestments,
      '2012-01-01',
      idStockApple,
      InvestmentType.dividend,
      DataSimulatorConstants.appleDividendQuantity,
      DataSimulatorConstants.appleDividendPrice,
    );
    addInvestment(
      accountForInvestments,
      '2020-08-22',
      idStockApple,
      InvestmentType.buy,
      DataSimulatorConstants.appleTradeQuantity,
      DataSimulatorConstants.appleBuyPriceSecond,
    );

    addInvestment(
      accountForInvestments,
      '2012-07-26',
      idStockFord,
      InvestmentType.buy,
      DataSimulatorConstants.fordTradeQuantity,
      DataSimulatorConstants.fordBuyPrice,
    );
    addInvestment(
      accountForInvestments,
      '2013-01-15',
      idStockFord,
      InvestmentType.sell,
      DataSimulatorConstants.fordTradeQuantity,
      DataSimulatorConstants.fordSellPrice,
    );
  }

  /// Generates sample loan transfer and repayment activity.
  void generateLoans({
    required CreateTransferTransactionCallback createTransferTransaction,
    required AddTransactionCallback addTransaction,
  }) {
    double loanAmount = DataSimulatorConstants.loanInitialAmount;
    final double loanRate = DataSimulatorConstants.loanRatePercent / DataSimulatorConstants.inflationPercentDivisor;
    double monthlyPayment = DataSimulatorConstants.loanMonthlyPayment;

    createTransferTransaction(
      accountSource: accountBankCanada,
      accountDestination: accountStartupLoan,
      date: simulator_utils.getDateShiftedByYears(
        DataSimulatorConstants.loanStartYearsBack,
        DataSimulatorConstants.loanStartMonth,
        DataSimulatorConstants.loanStartDay,
      ),
      categoryId: accountStartupLoan.fieldCategoryIdForPrincipal.value,
      amount: -loanAmount,
      memo: SharedSimulationStrings.simMemoInvestMars,
    );

    final List<DateTime> dates = simulator_utils.generateListOfDates(
      yearInThePast: DataSimulatorConstants.loanScheduleYearsBack,
      howManyPerYear: monthsPerYear,
      dayOfTheMonth: DataSimulatorConstants.loanPaymentDay,
    );

    for (final DateTime date in dates) {
      if (loanAmount < DataSimulatorConstants.zeroAmount) {
        break;
      }

      final double annuallyInterest = loanAmount * loanRate;
      double monthlyInterest = annuallyInterest / monthsPerYear;
      double principalForThisMonday = monthlyPayment - monthlyInterest;
      if (isConsideredZero(monthlyInterest)) {
        monthlyInterest = DataSimulatorConstants.zeroAmount;
        principalForThisMonday = loanAmount;
        monthlyPayment = principalForThisMonday;
        loanAmount = DataSimulatorConstants.zeroAmount;
      }

      loanAmount -= principalForThisMonday;

      Data().loanPayments.appendNewMoneyObject(
        LoanPayment(
          id: unsetId,
          accountId: accountStartupLoan.uniqueId,
          date: date,
          principal: -principalForThisMonday,
          interest: monthlyInterest,
          memo: '',
          data: Data(),
        ),
      );

      addTransaction(
        account: accountBankCanada,
        date: date,
        payeeId: Data().payees.getOrCreate(SharedSimulationStrings.simPayeeMarsProject).uniqueId,
        amount: monthlyPayment,
        memo: SharedSimulationStrings.simMemoPayBackInvestment,
      );
    }
  }
}
