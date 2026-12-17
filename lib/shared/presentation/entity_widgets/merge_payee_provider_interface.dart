import 'package:material_ui/material_ui.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// Abstract interface for providing merge payee functionality
/// This allows decoupling Transaction from specific merge implementations
abstract class MergePayeeProvider {
  /// Shows the merge payee dialog for the given transactions
  void showMergePayee(
    BuildContext context,
    Payee payee,
    Iterable<Transaction> transactions,
    DataAbstract data,
  );
}
