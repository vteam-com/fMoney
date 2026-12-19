import 'package:money/data/models/data_object_model.dart';
import 'package:money/shared/domain/account_operations_interface.dart';
import 'package:money/shared/domain/category_operations_interface.dart';
import 'package:money/shared/domain/data_change_operations_interface.dart';
import 'package:money/shared/domain/investment_operations_interface.dart';
import 'package:money/shared/domain/payee_operations_interface.dart';
import 'package:money/shared/domain/security_operations_interface.dart';
import 'package:money/shared/domain/transaction_operations_interface.dart';

/// The data access entities hold, typed by the entities they resolve: account [A], payee [P], category [C],
/// security [S], investment [I] and transaction [T].
///
/// It names no entity itself, so an entity can depend on it without an import cycle: each entity binds
/// the types it can import and leaves the others as `DataObject`. The Transaction aggregate (transaction,
/// transfer, investment and the transaction helpers) is the one deliberate cycle, marked `// ignore: fcheck_layers`;
/// any other entity-to-entity import must follow the existing direction.
abstract class EntityDataOperations<
  A extends DataObject,
  P extends DataObject,
  C extends DataObject,
  S extends DataObject,
  I extends DataObject,
  T extends DataObject
>
    implements
        DataChangeOperations,
        AccountOperations<A>,
        PayeeOperations<P>,
        CategoryOperations<C>,
        SecurityOperations<S>,
        InvestmentOperations<I>,
        TransactionOperations<T> {
  /// Turns [transactionSource] into a transfer to [destinationAccount], creating the other side, and returns that
  /// other side.
  T makeTransferLinkage({required T transactionSource, required A destinationAccount});

  /// Makes the transfer of [transaction] go to [relatedAccount], moving its other side there, or, without
  /// [relatedAccount], unlinks the former other side of a [transaction] that is no longer a transfer.
  void verifyApplyTransfer({required T transaction, required A? relatedAccount});
}
