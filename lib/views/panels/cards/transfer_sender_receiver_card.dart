import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/views/panels/cards/money_transaction_card.dart';
import 'package:money/widgets/pure/name_value_flow_widget.dart';

/// Displays a view that shows the sender and receiver information for a transfer.
///
/// This widget is a part of the `view_transfers` sub-view in the home screen of the app.
/// It takes a [Transfer] object as a required parameter and renders two [TransactionCard] widgets, one for the
/// sender and one for the receiver, side by side when the width allows, in a [SingleChildScrollView].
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
      TransactionCard(title: AppL10n.tr(AppTranslationKeys.sender), transaction: transfer.senderTransaction),
      TransactionCard(title: AppL10n.tr(AppTranslationKeys.receiver), transaction: transfer.receiverTransaction),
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
