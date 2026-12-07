// Imports
// The following lines import necessary libraries and packages for the file.
import 'package:money/data/models/data_object_model.dart';
import 'package:money/shared/domain/account_aliases_collection.dart';
import 'package:money/shared/domain/accounts_collection.dart';
import 'package:money/shared/domain/aliases_collection.dart';
import 'package:money/shared/domain/categories_collection.dart';
import 'package:money/shared/domain/currencies_collection.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/events_collection.dart';
import 'package:money/shared/domain/investments_collection.dart';
import 'package:money/shared/domain/loan_payments_collection.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/online_accounts_collection.dart';
import 'package:money/shared/domain/payees_collection.dart';
import 'package:money/shared/domain/rent_buildings_collection.dart';
import 'package:money/shared/domain/rental_units_collection.dart';
import 'package:money/shared/domain/securities_collection.dart';
import 'package:money/shared/domain/splits_collection.dart';
import 'package:money/shared/domain/stock_splits_collection.dart';
import 'package:money/shared/domain/transaction_extras_collection.dart';
import 'package:money/shared/domain/transactions_collection.dart';

/// Owns all MoneyObjects managers, their table ordering, and the dependency injection
/// that wires each manager to the active [DataAbstract] implementation.
class DataCollections {
  DataCollections({required DataAbstract data}) {
    tables = <MoneyObjects<DataObject>>[
      accountAliases, // 1
      aliases, // 3
      categories, // 4
      currencies, // 5
      loanPayments, // 7
      onlineAccounts, // 8
      payees, // 9
      transactionExtras, // 15
      transactions, // 16
      // Keep in this order - must come after Transactions
      splits, // 13
      // Keep in this order
      stockSplits, // 14
      investments, // 6 Must be locate after [stockSplits]
      securities, // 12 Must be locate after [investments]

      accounts, // 2
      // Can be last
      rentBuildings, // 10
      rentUnits, // 11
      events,
    ];

    // Inject data interface to managers
    accounts.data = data;
    aliases.data = data;
    categories.data = data;
    payees.data = data;
    investments.data = data;
    loanPayments.data = data;
    securities.data = data;
    rentBuildings.data = data;
    splits.data = data;
    events.data = data;
    transactions.data = data;
    stockSplits.data = data;

    // Note: Some data managers use dependency injection (accounts, aliases, categories, payees, investments, loanPayments, securities, rentBuildings, splits, events, transactions)
    // while others use the global Data() singleton directly for cross-collection access
  }

  late final List<MoneyObjects<DataObject>> tables;

  /// 1 Account Aliases
  final AccountAliases accountAliases = AccountAliases();

  /// 2 Accounts
  final Accounts accounts = Accounts();

  /// 3 Aliases of Payees
  final Aliases aliases = Aliases();

  /// 4 Categories of Transactions
  final Categories categories = Categories();

  /// 5 Currencies definitions used in the money files
  final Currencies currencies = Currencies();

  /// 16 Events
  final Events events = Events();

  /// 6 Investment transactions
  final Investments investments = Investments();

  /// 7
  final LoanPayments loanPayments = LoanPayments();

  /// 8
  final OnlineAccounts onlineAccounts = OnlineAccounts();

  /// 9
  final Payees payees = Payees();

  /// 10
  final RentBuildings rentBuildings = RentBuildings();

  /// 11
  final RentUnits rentUnits = RentUnits();

  /// 12
  final Securities securities = Securities();

  /// 13
  final Splits splits = Splits();

  /// 14
  final StockSplits stockSplits = StockSplits();

  /// 15
  final TransactionExtras transactionExtras = TransactionExtras();

  /// 16 All Transactions in the Money file
  final Transactions transactions = Transactions();
}
