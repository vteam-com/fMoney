import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/card_statement_model.dart';
import 'package:money/shared/domain/card_statement_outcome_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';

/// Builds the Paid On cell of [transaction] in [field], which shows [statement] (closed, started unpaid or paid by
/// it): its short marker, with the statement's summary as tooltip.
Widget buildPaidOnCellWidget(Transaction transaction, AnyField field, CardStatement statement) {
  return Tooltip(
    message: cardStatementSummary(statement, transaction.instanceOfAccount?.getAccountCurrencyAsText() ?? ''),
    child: buildFieldValueWidget(transaction, field),
  );
}

/// Returns the one-line summary of [statement], its amounts in [currency]: its dates, charges and balance, then
/// what paid it, by how much it is off, or that it is unpaid.
String cardStatementSummary(CardStatement statement, String currency) {
  String amount(double value) => getAmountAsStringUsingCurrency(value, iso4217code: currency);
  final Transaction? payment = statement.payment;
  final Map<String, String> params = <String, String>{
    'from': dateToString(statement.first.fieldDateTime.value),
    'to': dateToString(statement.last.fieldDateTime.value),
    'charges': amount(statement.charges),
    'balance': amount(statement.balance),
    if (payment != null) ...<String, String>{
      'paid': amount(payment.fieldAmount.value.asDouble()),
      'date': payment.dateTimeAsString,
      'difference': amount(statement.difference),
    },
  };
  return AppL10n.tr(switch (statement.outcome) {
    CardStatementOutcome.paid => AppTranslationKeys.cardStatementPaidSummary,
    CardStatementOutcome.mismatched => AppTranslationKeys.cardStatementMismatchSummary,
    CardStatementOutcome.unpaid => AppTranslationKeys.cardStatementUnpaidSummary,
  }, params: params);
}
