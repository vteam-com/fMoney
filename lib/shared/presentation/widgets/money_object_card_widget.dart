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
import 'package:money/widgets/pure/glass_group_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/section_card_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/widgets_domain/data_object_widgets_helper.dart';

const double _adaptiveBoxHeight = 300.0;

const int _dividerAlpha = 100;

/// The fields of a [T] money object, filling the width they get, with its edit, merge and delete actions.
class MoneyObjectCard<T extends DataObject> extends StatelessWidget {
  const MoneyObjectCard({
    required this.title,
    super.key,
    this.moneyObject,
    this.onEdit,
    this.onMergeWith,
    this.onDelete,
    this.showActions = true,
    this.visibleHeight = double.infinity,
  });
  final T? moneyObject;
  final void Function(BuildContext, List<T>)? onDelete;
  final void Function(BuildContext, List<T>)? onEdit;
  final void Function(BuildContext, T?)? onMergeWith;

  /// False to leave the actions to the host, such as the side panel's header.
  final bool showActions;
  final String title;

  /// The height its host shows without scrolling, which the fields fit when the width allows.
  final double visibleHeight;

  @override
  Widget build(BuildContext context) {
    final T? instance = moneyObject;
    // Apple's grouped list without its fill: the title and actions above, the fields flowing to fill the width, on
    // the host's own background.
    return SectionCard(
      title: title.isEmpty ? null : title,
      filled: false,
      trailing: instance == null || !showActions
          ? null
          : GlassGroup(
              children: buildMoneyObjectCardActions<T>(
                context,
                instance,
                onEdit: onEdit,
                onMergeWith: onMergeWith,
                onDelete: onDelete,
              ),
            ),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (instance == null)
          Text(AppL10n.tr(AppTranslationKeys.notFound))
        else
          buildNamesValuesFlow(instance, builders: entityWidgetBuilders, visibleHeight: visibleHeight),
      ],
    );
  }
}

/// Builds the merge, edit, delete and copy buttons of [instance], for its card or a header showing its details.
List<Widget> buildMoneyObjectCardActions<T extends DataObject>(
  BuildContext context,
  T instance, {
  void Function(BuildContext, List<T>)? onEdit,
  void Function(BuildContext, T?)? onMergeWith,
  void Function(BuildContext, List<T>)? onDelete,
}) {
  return <Widget>[
    if (onMergeWith != null) buildMergeButton(() => onMergeWith(context, instance)),
    if (onEdit != null) buildEditButton(() => onEdit(context, <T>[instance])),
    if (onDelete != null) buildDeleteButton(() => onDelete(context, <T>[instance])),
    buildCopyButton(
      () => copyToClipboardAndInformUser(context, instance.getPersistableJSon().toString()),
      key: const Key('key_copy_money_object_card'),
      tooltip: AppL10n.tr(AppTranslationKeys.copyToClipboard),
    ),
  ];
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
