import 'package:money/data/models/data_object_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widgets_helper.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/pure/box_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/section_card_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/widgets_domain/data_object_widgets_helper.dart';

const double _adaptiveBoxHeight = 300.0;

/// The card is as wide as a sheet's content, not the whole panel.
const double _cardMaxWidth = 500.0;
const int _dividerAlpha = 100;

/// A card showing the fields of a [T] money object, with its edit, merge and delete actions.
class MoneyObjectCard<T extends DataObject> extends StatelessWidget {
  const MoneyObjectCard({
    required this.title,
    super.key,
    this.moneyObject,
    this.onEdit,
    this.onMergeWith,
    this.onDelete,
  });

  final T? moneyObject;
  final void Function(BuildContext, List<T>)? onDelete;
  final void Function(BuildContext, List<T>)? onEdit;
  final void Function(BuildContext, T?)? onMergeWith;
  final String title;

  @override
  Widget build(BuildContext context) {
    final T? instance = moneyObject;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
      // Apple's inset grouped list: the title and actions above, the fields as rows between hairlines.
      child: SectionCard(
        title: title.isEmpty ? null : title,
        trailing: instance == null ? null : _buildActions(context, instance),
        separated: true,
        children: instance == null
            ? <Widget>[Text(AppL10n.tr(AppTranslationKeys.notFound))]
            : buildListOfNamesValuesWidgets(instance, builders: entityWidgetBuilders, onEdit: null, compact: true),
      ),
    );
  }

  /// Builds the card's merge, edit, delete and copy buttons for [instance].
  Widget _buildActions(BuildContext context, T instance) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (onMergeWith != null) buildMergeButton(() => onMergeWith?.call(context, instance)),
        if (onEdit != null) buildEditButton(() => onEdit?.call(context, <T>[instance])),
        if (onDelete != null) buildDeleteButton(() => onDelete?.call(context, <T>[instance])),
        buildCopyButton(
          () => copyToClipboardAndInformUser(context, instance.getPersistableJSon().toString()),
          key: const Key('key_copy_money_object_card'),
          tooltip: AppL10n.tr(AppTranslationKeys.copyToClipboard),
        ),
      ],
    );
  }
}

/// Builds an adaptive box titled [title] listing [count] rows made by [itemBuilder], separated by dividers.
Widget buildAdaptiveBox({
  required BuildContext context,
  required String title,
  required int count,
  required IndexedWidgetBuilder itemBuilder,
  Widget? footer,
}) {
  return Box(
    height: _adaptiveBoxHeight,
    color: getColorTheme(context).primaryContainer,
    header: buildHeaderTitleAndCounter(
      context,
      title,
      count == 0 ? '' : getIntAsText(count),
    ),
    footer: footer,
    padding: SizeForPadding.huge,
    child: count == 0
        ? CenterMessage(
            message: AppL10n.tr(AppTranslationKeys.emptyListMessage, params: <String, String>{'items': title}),
          )
        : ListView.separated(
            itemCount: count,
            itemBuilder: itemBuilder,
            separatorBuilder: (BuildContext context, int _) => Divider(
              color: getColorTheme(context).onPrimaryContainer.withAlpha(_dividerAlpha),
            ),
          ),
  );
}
