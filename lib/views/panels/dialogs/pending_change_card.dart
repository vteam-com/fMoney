import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/presentation/helpers/field_change_model.dart';
import 'package:money/shared/presentation/helpers/mutation_groups_helper.dart';
import 'package:money/widgets/pure/diff_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';

/// Width of the field names in front of their values, when the card is wide enough for both side by side.
const double _labelColumnWidth = 160;

/// The pending change of one object, as a person reads it: one row per field it changes, the field's name and its
/// value (struck through when removed, old then new when changed).
///
/// A modified object's card is titled with the object, as its rows list only what changed; an added or deleted
/// one's rows already describe it whole, so its id alone is the title.
///
/// When [isNarrow] each field's name sits above its values, so long values keep the room.
class PendingChangeCard extends StatelessWidget {
  /// Creates the card of [object], one of [collection], laid out for a narrow room when [isNarrow].
  const PendingChangeCard({required this.object, required this.collection, required this.isNarrow, super.key});

  /// The collection [object] belongs to, which rebuilds it as it was before its changes.
  final MoneyObjects<DataObject> collection;

  /// Whether the room is too narrow to set names and values side by side.
  final bool isNarrow;

  /// The changed object.
  final DataObject object;

  @override
  Widget build(BuildContext context) {
    final String id = '#${object.uniqueId}';
    final bool rowsDescribeObject = object.mutation == MutationType.inserted || object.mutation == MutationType.deleted;
    return SectionCard(
      title: rowsDescribeObject ? id : object.getRepresentation(),
      detail: rowsDescribeObject ? null : id,
      separated: true,
      children: <Widget>[
        for (final FieldChange change in describeFieldChanges(object, collection)) _buildField(context, change),
      ],
    );
  }

  /// Builds the row of [change]: the field's name beside its values, or above them when [isNarrow].
  Widget _buildField(BuildContext context, FieldChange change) {
    final Widget label = Text(
      change.label,
      style: TextStyle(color: getColorTheme(context).onSurfaceVariant),
    );
    final Widget values = _buildValues(change);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SizeForPadding.small),
      child: isNarrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: SizeForPadding.nano,
              children: <Widget>[label, values],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(width: _labelColumnWidth, child: label),
                Expanded(child: values),
              ],
            ),
    );
  }

  /// Builds the values of [change], each as wide as its text: the new value alone when added, the old one struck
  /// through when removed, else the old one, an arrow and the new one, each tinted as what changes.
  Widget _buildValues(FieldChange change) {
    return Wrap(
      spacing: SizeForPadding.normal,
      runSpacing: SizeForPadding.nano,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (change.before.isNotEmpty) diffTextOldValue(change.before),
        if (change.before.isNotEmpty && change.after.isNotEmpty)
          const Icon(CupertinoIcons.arrow_right, size: SizeForIcon.small),
        if (change.after.isNotEmpty) diffTextNewValue(change.after),
      ],
    );
  }
}
