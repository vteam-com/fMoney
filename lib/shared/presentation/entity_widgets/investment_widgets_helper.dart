import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/widgets/list/list_item_card.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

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
      getInvestmentTypeTextFromValue(investment.fieldInvestmentType.value),
      formatDoubleTrimZeros(investment.effectiveUnits),
      investment.transactionInstance?.accountName ?? '',
    ]),
    rightTopAsWidget: WidgetFromData(
      amountModel: AmountModel(amount: investment.activityAmount),
      size: DataWidgetSize.title,
    ),
    rightBottomAsString: dateToString(investment.date),
  );
}
