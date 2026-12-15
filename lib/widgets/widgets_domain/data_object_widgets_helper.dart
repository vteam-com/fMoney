import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/form_field_switch_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';
import 'package:money/widgets/pure/name_value_flow_widget.dart';
import 'package:money/widgets/widgets_domain/data_object_widget_builders_model.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';

/// Builds the name/value pairs of [instance]'s detail-panel fields as a [NameValueFlow] that fills the width it gets,
/// followed by the object's ID; [builders] supply the entity-specific value widgets and editors.
///
/// With [onEdit], each field that can be set shows its editor in place of its value, captioned like the value it
/// replaces, and [onEdit] hears each change; the others still show their value. [visibleHeight] is the height the
/// host shows without scrolling, which the flow fits when the width allows ([NameValueFlow.visibleHeight]).
Widget buildNamesValuesFlow(
  DataObject instance, {
  required DataObjectWidgetBuilders builders,
  void Function(bool /* wasModified */)? onEdit,
  double visibleHeight = double.infinity,
}) {
  if (instance.fieldDefinitions.isEmpty) {
    return _buildNoFieldsMessage(instance);
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      NameValueFlow(
        visibleHeight: visibleHeight,
        entries: <NameValueEntry>[
          for (final AnyField field in instance.getFieldDefinitionsForPanel())
            (
              label: field.label,
              value: onEdit != null && field.canSetValue
                  ? _buildFieldEditor(instance, field, builders, onEdit)
                  : builders.buildFieldWidget(instance, field) ??
                        buildFieldValueWidgetForDetailView(field, field.getValueForDisplay(instance)),
            ),
        ],
      ),
      _buildIdFooter(instance),
    ],
  );
}

/// Builds the message shown for [instance] when it has no fields to list.
Widget _buildNoFieldsMessage(DataObject instance) {
  return CenterMessage(
    message: AppL10n.tr(
      AppTranslationKeys.noFieldsFoundForItem,
      params: <String, String>{'item': instance.toString()},
    ),
  );
}

/// Builds the centered "ID: n" line that ends the fields of [instance], in the secondary label style: muted, yet it
/// keeps its contrast on any surface, where fading it with opacity would not.
Widget _buildIdFooter(DataObject instance) {
  return Builder(
    builder: (BuildContext context) => Padding(
      padding: const EdgeInsets.all(SizeForPadding.medium),
      child: DefaultTextStyle.merge(
        style: getSecondaryTextStyle(context),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(AppL10n.tr(AppTranslationKeys.idLabel)),
            SelectableText(instance.uniqueId.toString()),
          ],
        ),
      ),
    ),
  );
}

/// Builds the editor of [field] on [instance], without a label of its own: the flow captions it. [builders] may supply
/// an entity-specific one; [onEdited] hears each change.
Widget _buildFieldEditor(
  DataObject instance,
  AnyField field,
  DataObjectWidgetBuilders builders,
  void Function(bool /* wasModified */) onEdited,
) {
  final Widget? custom = builders.buildEditWidget(instance, field, onEdited);
  if (custom != null) {
    return custom;
  }
  return switch (field.type) {
    FieldType.toggle => SwitchFormField(
      title: field.label,
      initialValue: field.getValueForDisplay(instance) as bool,
      isReadOnly: false,
      validator: null,
      onSaved: (bool? value) {
        field.setValue(instance, value);
        onEdited(true);
      },
    ),
    FieldType.widget => _buildTextEditor(
      instance,
      field,
      field.getValueForSerialization(instance).toString(),
      onEdited,
    ),
    _ => _buildTextEditor(instance, field, field.getString(field.getValueForDisplay(instance)), onEdited),
  };
}

/// Builds a text field starting with [text] that sets [field] of [instance] as the user types; [onEdited] hears each
/// change.
Widget _buildTextEditor(DataObject instance, AnyField field, String text, void Function(bool) onEdited) {
  return MyTextInput(
    initialValue: text,
    onChanged: (String value) {
      field.setValue(instance, value);
      onEdited(false);
    },
    onFieldSubmitted: (String _) => onEdited(false),
  );
}
