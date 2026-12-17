import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/rental_category_role_enum.dart';
import 'package:money/shared/domain/rental_pnl_model.dart';
import 'package:money/widgets/components/label_and_value_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/section_card_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

const double _percentageScale = 100.0;

/// Widest the card gets beside the other years' cards.
const double _cardMaxWidth = 300.0;

/// A rental's profit and loss for a year (or [customTitle]'s period): its income, expenses by kind, profit and how
/// the profit is distributed, in the app's card with a copy button.
class RentalPnLCard extends StatelessWidget {
  const RentalPnLCard({
    required this.pnl,
    super.key,
    this.customTitle,
    this.onCaptionTap,
  });
  final String? customTitle;
  final void Function(RentalCategoryRole role)? onCaptionTap;
  final RentalPnL pnl;
  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: customTitle ?? pnl.date.year.toString(),
      maxWidth: _cardMaxWidth,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      trailing: buildCopyButton(
        () => copyToClipboardAndInformUser(context, pnl.toString()),
        key: const Key('key_card_copy_to_clipboard'),
        tooltip: AppL10n.tr(AppTranslationKeys.copyToClipboard),
      ),
      children: <Widget>[
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.incomeLabel),
          amount: pnl.income,
          currencyIso4217: pnl.currency,
          onCaptionTap: _tapHandlerForAmountType(RentalCategoryRole.income),
        ),
        gapHuge(),
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.expenseLabel),
          amount: pnl.expenses,
          currencyIso4217: pnl.currency,
        ),
        gapNormal(),
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.interest),
          amount: pnl.amountOf(RentalCategoryRole.interest),
          currencyIso4217: pnl.currency,
          onCaptionTap: _tapHandlerForAmountType(RentalCategoryRole.interest),
          small: true,
        ),
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.maintenance),
          amount: pnl.amountOf(RentalCategoryRole.maintenance),
          currencyIso4217: pnl.currency,
          onCaptionTap: _tapHandlerForAmountType(RentalCategoryRole.maintenance),
          small: true,
        ),
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.management),
          amount: pnl.amountOf(RentalCategoryRole.management),
          currencyIso4217: pnl.currency,
          onCaptionTap: _tapHandlerForAmountType(RentalCategoryRole.management),
          small: true,
        ),
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.repairs),
          amount: pnl.amountOf(RentalCategoryRole.repairs),
          currencyIso4217: pnl.currency,
          onCaptionTap: _tapHandlerForAmountType(RentalCategoryRole.repairs),
          small: true,
        ),
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.taxes),
          amount: pnl.amountOf(RentalCategoryRole.taxes),
          currencyIso4217: pnl.currency,
          onCaptionTap: _tapHandlerForAmountType(RentalCategoryRole.taxes),
          small: true,
        ),
        gapHuge(),
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.profit),
          amount: pnl.profit,
          currencyIso4217: pnl.currency,
        ),
        gapNormal(),
        distribution(),
      ],
    );
  }

  /// Builds a distribution list widget showing percentage allocations.
  Widget distribution() {
    final List<Widget> widgets = <Widget>[];

    // Named by their owner, never empty
    pnl.distributions.forEach((String name, double percentage) {
      widgets.add(
        LabelAndValue.amount(
          caption: '  $name',
          amount: pnl.profit * (percentage / _percentageScale),
          currencyIso4217: pnl.currency,
          small: true,
        ),
      );
    });

    return Column(children: widgets);
  }

  /// Returns a tap callback for the supplied amount row type when interactivity is enabled.
  VoidCallback? _tapHandlerForAmountType(RentalCategoryRole role) {
    if (onCaptionTap == null) {
      return null;
    }
    return () {
      onCaptionTap!(role);
    };
  }
}
