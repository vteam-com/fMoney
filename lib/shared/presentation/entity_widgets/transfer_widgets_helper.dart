import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/widgets/list/list_item_card.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

/// Arrow pointing from the sending account to the receiving one.
const String _transferArrow = '→ ';

/// Builds the small-screen card for [transfer]: sender, then receiver with memo and any issue, amount and date.
Widget buildTransferSmallScreenWidget(Transfer transfer) {
  return MyListItemAsCard(
    leftTopAsString: transfer.senderAccountName,
    leftBottomAsString: joinCardDetails(<String>[
      '$_transferArrow${transfer.receiverAccountName}',
      transfer.getMemoSource(),
      transfer.getTroubleshoot(),
    ]),
    rightTopAsWidget: WidgetFromData(
      amountModel: transfer.source!.fieldAmount.value,
      size: DataWidgetSize.title,
    ),
    rightBottomAsString: dateToString(transfer.geSenderTransactionDate()),
  );
}
