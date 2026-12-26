import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/file_save_captions_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/helpers/field_change_model.dart';
import 'package:money/shared/presentation/helpers/mutation_group_model.dart';
import 'package:money/shared/presentation/helpers/mutation_groups_helper.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/views/panels/dialogs/pending_change_card.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/dialogs/mutation_type_display_helper.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

const double _dialogWidth = 600.0;
const double _dialogHeight = 900.0;
const int _zeroIndex = 0;

/// Between the old and the new value of a field in the changes copied as text.
const String _changeArrow = ' → ';

/// Indents the fields of an object in the changes copied as text.
const String _fieldIndent = '  ';

/// Below this width the list sets each field's name above its values, and the kinds of change read as counts.
const double _narrowWidth = 480.0;

/// Displays a dialog showing pending changes (added, modified, deleted items).
///
/// This dialog allows users to review changes before saving them to the open file.
/// It presents the changes grouped by type (inserted, changed, deleted) and
/// further categorized by the type of data affected (e.g., accounts, transactions).
class PendingChangesDialog extends StatefulWidget {
  /// Creates a new instance of the [PendingChangesDialog], listing [changes].
  const PendingChangesDialog({super.key, required this.changes});

  /// The pending changes of each kind, in display order.
  final List<Mutations> changes;

  @override
  State<PendingChangesDialog> createState() => _PendingChangesDialogState();

  /// Shows the pending changes dialog.
  ///
  /// [context] The build context to use.
  static void show(BuildContext context) {
    final List<Mutations> changes = <Mutations>[
      for (final MutationType type in pendingMutationTypes) Mutations(typeOfMutation: type)..initMutationList(),
    ];
    adaptiveScreenSizeDialog(
      context: context,
      title: AppL10n.tr(AppTranslationKeys.pendingChanges),
      // its own Close button, to set the copy button before it
      showCloseButton: false,
      child: SizedBox(
        width: _dialogWidth,
        height: _dialogHeight,
        child: PendingChangesDialog(changes: changes),
      ),
      actionButtons: <Widget>[
        if (changes.any((Mutations m) => m.count > 0))
          buildCopyButton(
            () => _copyAllChanges(context, changes),
            tooltip: AppL10n.tr(AppTranslationKeys.copyChangesToClipboard),
          ),
        MyButton(
          key: Constants.keyButtonCancel,
          text: AppL10n.tr(AppTranslationKeys.close),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        MyButton(
          text: saveCaption(downloads: DataFileController.to.savesByDownload),
          onPressed: () {
            // close the review first: the save shows its own progress panel
            Navigator.of(context).pop(true);
            DataFileController.to.onSave();
          },
        ),
      ],
    );
  }

  /// Copies the [changes] of every kind and table as plain text, not only those shown.
  static void _copyAllChanges(BuildContext context, List<Mutations> changes) => copyToClipboardAndInformUser(
    context,
    <String>[
      for (final Mutations m in changes)
        if (m.count > 0) m.asText(),
    ].join(SharedStrings.lineFeed),
  );
}

class _PendingChangesDialogState extends State<PendingChangesDialog> {
  /// The pending changes of each kind, in display order.
  late final List<Mutations> _data = widget.changes;

  /// Index in [_data] of the kind of change shown.
  int _displayMutationType = _zeroIndex;
  @override
  void initState() {
    super.initState();
    // start on the first kind that has changes
    final int firstWithChanges = _data.indexWhere((Mutations m) => m.count > 0);
    _displayMutationType = firstWithChanges < _zeroIndex ? _zeroIndex : firstWithChanges;
  }

  @override
  Widget build(BuildContext context) {
    final Mutations selectedMutationType = _data[_displayMutationType];
    // one decision for the whole list, from the room the dialog gives it
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final bool isNarrow = constraints.maxWidth < _narrowWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(child: _buildKindSelector(isNarrow)),
            gapHuge(),
            _buildTableSelector(selectedMutationType),
            gapHuge(),
            Expanded(child: _buildChangesOfSelectedTable(selectedMutationType, isNarrow)),
          ],
        );
      },
    );
  }

  /// Builds the list of the changes of the table picked in [mutations], one card per object, built as they scroll
  /// into view; says there are none when the kind has no changes.
  Widget _buildChangesOfSelectedTable(Mutations mutations, bool isNarrow) {
    if (mutations.selectedGroup >= mutations.mutationGroups.length) {
      return CenterMessage(
        message: AppL10n.tr(AppTranslationKeys.noItemsWereTitle, params: <String, String>{'title': mutations.title}),
      );
    }
    final MutationGroup group = mutations.mutationGroups[mutations.selectedGroup];
    return ListView.separated(
      itemCount: group.objects.length,
      itemBuilder: (BuildContext _, int index) =>
          PendingChangeCard(object: group.objects[index], collection: group.collection, isNarrow: isNarrow),
      separatorBuilder: (BuildContext _, int _) => gapLarge(),
    );
  }

  /// Builds the choice of the kind of change shown: added, modified or deleted, each with its count; when
  /// [isNarrow] each reads as the toolbar badge does, such as "+2", its caption in its tooltip.
  Widget _buildKindSelector(bool isNarrow) {
    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        for (int i = _zeroIndex; i < _data.length; i++)
          ButtonSegment<int>(
            value: i,
            tooltip: isNarrow ? _data[i].fullTitle : null,
            label: Text(
              isNarrow ? '${_data[i].typeOfMutation.prefix}${getIntAsText(_data[i].count)}' : _data[i].fullTitle,
              // the selected segment sits on the accent tint, so it keeps the selector's own text color
              style: i == _displayMutationType ? null : TextStyle(color: _data[i].typeOfMutation.getColor(context)),
            ),
          ),
      ],
      selectedId: _displayMutationType,
      onSelectionChanged: (int newSelection) => setState(() => _displayMutationType = newSelection),
    );
  }

  /// Builds the choice of the table whose changes are listed, each with its count in the color of the kind of
  /// change, on as many lines as the tables need.
  Widget _buildTableSelector(Mutations mutations) {
    final Color countColor = mutations.typeOfMutation.getColor(context);
    return Center(
      child: mySegmentSelector(
        context: context,
        wraps: true,
        segments: <ButtonSegment<int>>[
          for (int i = _zeroIndex; i < mutations.mutationGroups.length; i++)
            ButtonSegment<int>(
              value: i,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: SizeForPadding.small,
                children: <Widget>[
                  Text(mutations.mutationGroups[i].title),
                  Text(
                    getIntAsText(mutations.mutationGroups[i].objects.length),
                    style: TextStyle(color: countColor),
                  ),
                ],
              ),
            ),
        ],
        selectedId: mutations.selectedGroup,
        onSelectionChanged: (int newSelection) => setState(() => mutations.selectedGroup = newSelection),
      ),
    );
  }
}

/// Represents a group of mutations of a specific type (e.g., added accounts, modified transactions).
class Mutations {
  /// Constructs a new instance of the [Mutations] class.

  Mutations({required this.typeOfMutation});

  /// The number of mutations in this group.
  int count = 0;

  /// The list of mutation groups within this type.
  List<MutationGroup> mutationGroups = <MutationGroup>[];

  /// The currently selected group within this type.
  int selectedGroup = 0;

  /// The title of this mutation type (e.g., "added", "modified").
  String get title => AppL10n.tr(typeOfMutation.labelKey);

  /// The type of mutation (inserted, changed, deleted).
  final MutationType typeOfMutation;

  /// Returns a formatted title including the count of mutations.
  String get fullTitle {
    if (count == 0) {
      return AppL10n.tr(
        AppTranslationKeys.noneWithTitle,
        params: <String, String>{
          'title': title,
        },
      );
    }
    return '${getIntAsText(count)}${SharedStrings.space}$title';
  }

  /// Returns every change of this kind as plain text: the kind and its count, then, table by table, each object with
  /// its id and the fields it changes, the old value before the new one.
  String asText() {
    final StringBuffer text = StringBuffer()..writeln(fullTitle);
    for (final MutationGroup group in mutationGroups) {
      text
        ..writeln()
        ..writeln('${group.title}${SharedStrings.space}${getIntAsText(group.objects.length)}');
      for (final DataObject object in group.objects) {
        text.writeln('#${object.uniqueId}${SharedStrings.space}${object.getRepresentation()}');
        for (final FieldChange change in describeFieldChanges(object, group.collection)) {
          final String values = switch (typeOfMutation) {
            MutationType.inserted => change.after,
            MutationType.deleted => change.before,
            _ => '${change.before}$_changeArrow${change.after}',
          };
          text.writeln('$_fieldIndent${change.label}: $values');
        }
      }
    }
    return text.toString();
  }

  /// Initializes the list of mutations.
  void initMutationList() {
    count = 0;
    mutationGroups = getMutationGroups(Data(), typeOfMutation);

    for (final MutationGroup m in mutationGroups) {
      count += m.objects.length;
    }
  }
}
