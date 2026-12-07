import 'package:money/data/models/data_object_model.dart';

/// Loan payment lookups, typed by the loan payment entity [L] so this file never imports an entity.
abstract class LoanPaymentOperations<L extends DataObject> {
  /// Returns all loan payments.
  List<L> getLoanPayments();
}
