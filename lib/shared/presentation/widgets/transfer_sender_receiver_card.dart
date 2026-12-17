import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/widgets/money_object_card_widget.dart';
import 'package:money/widgets/pure/name_value_flow_widget.dart';

/// Displays a view that shows the sender and receiver information for a transfer.
///
/// The app's one view of a transfer's two legs, used by the Transfers and Transactions views and by the
/// potential-transfer sheet: a [MoneyObjectCard] for the sender and one for the receiver, side by side when the
/// width allows, in a [SingleChildScrollView].
class TransferSenderReceiver extends StatelessWidget {
  /// Constructs a [TransferSenderReceiver] widget with the given [Transfer] object.
  ///
  /// The [transfer] parameter is required and must not be null. It represents the transfer
  /// information that will be displayed in the widget.
  const TransferSenderReceiver({super.key, required this.transfer});

  final Transfer transfer;

  @override
  Widget build(BuildContext context) {
    final List<Widget> cards = <Widget>[
      MoneyObjectCard<Transaction>(
        title: AppL10n.tr(AppTranslationKeys.sender),
        moneyObject: transfer.senderTransaction,
      ),
      MoneyObjectCard<Transaction>(
        title: AppL10n.tr(AppTranslationKeys.receiver),
        moneyObject: transfer.receiverTransaction,
      ),
    ];
    // Side by side when each half still fits a column of fields, one above the other otherwise.
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final bool sideBySide =
            constraints.maxWidth >= cards.length * NameValueFlow.minColumnWidth + SizeForPadding.massive;
        return SingleChildScrollView(
          child: sideBySide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: SizeForPadding.massive,
                  children: <Widget>[for (final Widget card in cards) Expanded(child: card)],
                )
              : Column(spacing: SizeForPadding.massive, children: cards),
        );
      },
    );
  }
}
