import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/entity_data_operations_interface.dart';
import 'package:money/shared/domain/event_operations_interface.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/loan_payment_entity.dart';
import 'package:money/shared/domain/loan_payment_operations_interface.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/rent_unit_operations_interface.dart';
import 'package:money/shared/domain/rental_unit_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/stock_split_entity.dart';
import 'package:money/shared/domain/stock_split_operations_interface.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// Full data access used by the app, composed of role interfaces bound to the concrete entities.
///
/// Entities never import this file: they depend on [EntityDataOperations] or a single role instead, so this
/// interface adds no import cycle. The only entity cycle is the Transaction aggregate (transaction, transfer,
/// investment and the transaction helpers), which reference each other by design and are marked
/// `// ignore: fcheck_layers`.
abstract class DataAbstract
    implements
        EntityDataOperations<Account, Payee, Category, Security, Investment, Transaction>,
        StockSplitOperations<Security, StockSplit>,
        LoanPaymentOperations<LoanPayment>,
        EventOperations,
        RentUnitOperations<RentUnit> {
  static late DataAbstract _instance;

  /// The app-wide data access.
  static DataAbstract get instance => _instance;

  /// Sets the app-wide data access, also used by transactions built without one ([Transaction.sharedData]).
  static set instance(DataAbstract value) {
    _instance = value;
    Transaction.sharedData = value;
  }
}
