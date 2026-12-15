import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// Callback for adding a transaction with account/date/payee/category details.
typedef AddTransactionCallback = Transaction Function({
  required Account account,
  required DateTime date,
  int payeeId,
  int categoryId,
  double amount,
  String memo,
});

/// Callback for creating linked transfer transactions.
typedef CreateTransferTransactionCallback = Transaction Function({
  required Account accountSource,
  required Account accountDestination,
  required DateTime date,
  required double amount,
  required String memo,
  int categoryId,
});
