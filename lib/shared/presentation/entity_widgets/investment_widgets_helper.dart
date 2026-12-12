import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/widgets/list/list_item_card.dart';

/// Returns the [Investment]-specific editor for [field], or null for the generic one.
///
/// The investment type and trade type have no picker yet.
Widget? buildInvestmentFieldEditWidget(
  Investment investment,
  AnyField field,
  void Function(bool /* wasModified */) _,
) {
  if (field.isSameDefinition(investment.fieldInvestmentType) || field.isSameDefinition(investment.fieldTradeType)) {
    return Text(AppL10n.tr(AppTranslationKeys.noPicker));
  }
  return null;
}

/// Builds the small-screen card for [investment]: symbol with activity, units and account, amount and date.
Widget buildInvestmentSmallScreenWidget(Investment investment) {
  return MyListItemAsCard(
    leftTopAsString: investment.symbol,
    leftBottomAsString: joinCardDetails(<String>[
      investment.investmentTypeAsString,
      // Activities without units (a dividend, interest) leave them out rather than show 0
      if (investment.effectiveUnits != 0) formatDoubleTrimZeros(investment.effectiveUnits),
      investment.transactionInstance?.accountName ?? '',
    ]),
    rightTopAsAmount: AmountModel(amount: investment.activityAmount),
    rightBottomAsString: dateToString(investment.date),
  );
}
