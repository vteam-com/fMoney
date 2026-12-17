import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/loan_payment_entity.dart';
import 'package:money/widgets/list/list_item_card.dart';

/// Builds the small-screen card for [loanPayment]: its account, then the principal and interest in the account's
/// currency.
Widget buildLoanPaymentSmallScreenWidget(LoanPayment loanPayment) {
  final String currency = loanPayment.accountInstance?.getAccountCurrencyAsText() ?? Constants.defaultCurrency;
  return MyListItemAsCard(
    leftTopAsString: Account.getName(loanPayment.accountInstance),
    rightTopAsAmount: AmountModel(amount: loanPayment.fieldPrincipal.value.asDouble(), iso4217: currency),
    rightBottomAsString: getAmountAsStringUsingCurrency(
      loanPayment.fieldInterest.value.asDouble(),
      iso4217code: currency,
    ),
  );
}
