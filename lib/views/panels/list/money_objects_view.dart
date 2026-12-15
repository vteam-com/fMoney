import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/list_controller.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/presentation/dialogs/delete_money_objects_dialog.dart';
import 'package:money/shared/presentation/dialogs/mutate_money_object_dialog.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/shared/presentation/helpers/money_objects_filter_helper.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/shared/presentation/widgets/adaptable_list_view_widget.dart';
import 'package:money/shared/presentation/widgets/money_object_card_widget.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/views/panels/layout/side_panel_widget.dart';
import 'package:money/views/panels/list/money_objects_view_builders_helper.dart';
import 'package:money/views/panels/list/money_objects_view_selection_helper.dart';
import 'package:money/widgets/components/pivot_toggle_row_widget.dart';
import 'package:money/widgets/components/three_part_label_widget.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/list/column_filter_panel.dart';
import 'package:money/widgets/list/list_view.dart';
import 'package:money/widgets/list/multiple_selection_context_model.dart';
import 'package:money/widgets/list/view_header_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/widgets_domain/footer_accumulators_helper.dart';

/// Default transaction columns shown in the side panel "Transactions" list.
const List<String> sidePanelTransactionsColumnNames = <String>[
  columnIdDate,
  columnIdAccount,
  columnIdPayee,
  columnIdCategory,
  columnIdMemo,
  columnIdAmount,
];

/// Side panel transaction columns for views already scoped to a single payee.
const List<String> sidePanelTransactionsColumnNamesWithoutPayee = <String>[
  columnIdDate,
  columnIdAccount,
  columnIdCategory,
  columnIdMemo,
  columnIdAmount,
];

/// Base of the list views of money objects; each view supplies its own [ViewForMoneyObjectsState].
abstract class ViewForMoneyObjects extends StatefulWidget {
  const ViewForMoneyObjects({super.key});
}

/// State for view for money objects, typed by the entity [T] its main list shows.
abstract class ViewForMoneyObjectsState<T extends DataObject> extends State<ViewForMoneyObjects> {
  Fields<T> _fieldToDisplay = Fields<T>();
  FieldFilters _filterByFieldsValue = FieldFilters();
  String _filterByText = '';

  /// Says what the current filters show, set by whoever opened the view with them; empty for none.
  String _filterCaption = '';

  /// The filters [_filterCaption] describes, as [_filtersSignature] returned them.
  String _filtersOfCaption = '';
  final FooterAccumulators _footerAccumulators = FooterAccumulators();
  bool _isMultiSelectionOn = false;
  int _lastSelectedItemId = -1;

  /// The closed-accounts choice [list] was loaded with; the list reloads when the user flips it.
  bool _listIncludesClosedAccounts = false;
  final ValueNotifier<List<int>> _selectedItemsByUniqueId = ValueNotifier<List<int>>(<int>[]);
  bool _sortAscending = true;
  int _sortByFieldIndex = 0;
  final DataFileController dataController = DataFileController.to;
  bool firstLoadCompleted = false;
  final ListControllerMain lc = ListControllerMain();
  List<T> list = <T>[];
  List<ValueSelection> listOfValueSelected = <ValueSelection>[];
  void Function()? onAddTransaction;

  /// Called after Apply in this view's add or edit dialog with the items saved; null does nothing.
  void Function(List<T> edited)? onEditApplied;

  /// Called when the user right-clicks a row of the main list; null shows no menu.
  ListItemContextMenuCallback? onItemContextMenu;
  PreferenceController preferenceController = AppScope.instance.preferenceController;
  late final SidePanelSupport sidePanelOptions;
  bool supportsMultiSelection = false;
  late final ViewId viewId;
  @override
  void initState() {
    super.initState();
    firstLoad();
    this.sidePanelOptions = getSidePanelSupport();
  }

  @override
  Widget build(BuildContext context) {
    return buildViewContent(
      ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[
          preferenceController,
          dataController,
        ]),
        builder: (BuildContext _, Widget? _) {
          _reloadListIfClosedAccountsChoiceChanged();
          // inside the builder: a data change rebuilds only this part, and the footers must follow it
          footerAccumulators();
          final Key key = Key(
            '${preferenceController.includeClosedAccounts}|${list.length}|${areFiltersOn()}|${dataController.lastUpdateAsString}|${sidePanelOptions.selectedCurrency}}',
          );

          if (firstLoadCompleted == false) {
            return _buildLoadingScreen();
          }

          if (list.isEmpty) {
            return _buildInformUserOfEmptyList(key);
          }

          return AdaptiveViewWithList(
            key: key,
            top: buildHeader(),
            list: list,
            fieldDefinitions: _fieldToDisplay.definitions,
            filters: _filterByFieldsValue,
            selectedItemsByUniqueId: _selectedItemsByUniqueId,
            sortByFieldIndex: _sortByFieldIndex,
            sortAscending: _sortAscending,
            listController: lc,
            isMultiSelectionOn: _isMultiSelectionOn,
            onColumnHeaderTap: _changeListSortOrder,
            onColumnHeaderLongPress: onCustomizeColumn,
            getColumnFooterWidget: getColumnFooterWidget,
            onSelectionChanged: (int _) {
              lc.bookmark = lc.scrollController.offset;
              _selectedItemsByUniqueId.value = _selectedItemsByUniqueId.value.toList();
              saveLastUserChoicesOfView();
            },
            onItemTap: _onItemTap,
            onItemContextMenu: onItemContextMenu,
            flexBottom: preferenceController.isSidePanelExpanded ? 1 : 0,
            bottom: SidePanel(
              key: Key(
                '${settingKeySidePanel}currency|${sidePanelOptions.selectedCurrency}',
              ),
              isExpanded: preferenceController.isSidePanelExpanded,
              onExpanded: (bool isExpanded) {
                setState(() {
                  preferenceController.isSidePanelExpanded = isExpanded;
                });
              },
              selectedItems: _selectedItemsByUniqueId,

              // SubView
              sidePanelSupport: sidePanelOptions,

              // Currency
              getCurrencyChoices: getCurrencyChoices,
              currencySelected: sidePanelOptions.selectedCurrency,
              currencySelectionChanged: (int selected) {
                setState(() {
                  sidePanelOptions.selectedCurrency = selected;
                });
              },

              /// Actions
              getActionButtons: _buildActionButtons,
            ),
          );
        },
      ),
    );
  }

  /// Returns true if any filters (text or column) are currently active.
  bool areFiltersOn() {
    if (_filterByText.isEmpty && _filterByFieldsValue.isEmpty) {
      return false;
    }
    return true;
  }

  /// Allowed to be override by derived classes
  Widget buildHeader([Widget? child]) {
    ViewHeaderMultipleSelection? multipleSelectionOptions;
    if (supportsMultiSelection) {
      multipleSelectionOptions = ViewHeaderMultipleSelection(
        selectedItems: _selectedItemsByUniqueId,
        isMultiSelectionOn: _isMultiSelectionOn,
        onToggleMode: () {
          setState(() {
            _isMultiSelectionOn = !_isMultiSelectionOn;
            if (!_isMultiSelectionOn) {
              setSelectedItem(-1);
            }
          });
        },
      );
    }

    return ViewHeader(
      key: Key(_selectedItemsByUniqueId.value.length.toString()),
      title: getClassNamePlural(),
      itemCount: list.length,
      selectedItems: _selectedItemsByUniqueId,
      description: _filterCaption.isEmpty ? getDescription() : _filterCaption,
      highlightDescription: _filterCaption.isNotEmpty,
      multipleSelection: multipleSelectionOptions,
      getActionButtons: _buildActionButtons,
      textFilter: _filterByText,
      onTextFilterChanged: _onFilterTextChanged,
      activeFilters: describeActiveFilters(
        _filterByText,
        _filterByFieldsValue,
        fields: _fieldToDisplay.definitions,
      ),
      onClearAllFilters: areFiltersOn()
          ? () {
              // remove any filters from the view
              setState(() {
                _resetFiltersAndGetList();
              });
            }
          : null,
      onScrollToTop: () {
        lc.scrollToTop();
      },
      onScrollToSelection: () {
        if (_selectedItemsByUniqueId.value.isNotEmpty) {
          final int firstSelectedId = _selectedItemsByUniqueId.value.first;
          final int index = list.indexWhere(
            (T item) => item.uniqueId == firstSelectedId,
          );
          if (index != -1) {
            lc.scrollToIndex(index, list.length);
          }
        }
      },
      onScrollToBottom: () {
        lc.scrollToBottom();
      },
      child: child,
    );
  }

  /// Builds this view's pivot toggle row, one toggle per (key, label, total) of [pivots], [selectedPivot]
  /// flagging the active one; tapping a toggle selects it and refreshes the list.
  Widget buildStandardPivotToggleRow({
    Key? key,
    required List<bool> selectedPivot,
    required List<(Key?, String, String)> pivots,
  }) {
    return buildPivotToggleRow(
      key: key,
      context: context,
      isSelected: selectedPivot,
      padding: const EdgeInsets.only(bottom: SizeForPadding.medium),
      onPressed: (int index) => updatePivotSelectionAndRefresh(selectedPivot, index),
      children: <Widget>[
        for (final (Key? pivotKey, String label, String total) in pivots)
          ThreePartLabel(key: pivotKey, text1: label, small: true, isVertical: true, text2: total),
      ],
    );
  }

  /// Allowed to be override by derived classes
  Widget buildViewContent(Widget child) {
    return Container(color: getColorTheme(context).surface, child: child);
  }

  /// Clears all selected items and updates view state.
  void clearSelection() {
    _selectedItemsByUniqueId.value = <int>[];
    saveLastUserChoicesOfView();
  }

  /// Returns [items] as a list, keeping only those matching the current filters when [applyFilter] is true.
  List<E> filterList<E extends DataInterface>(Iterable<E> items, {required bool applyFilter}) {
    return items.where((E instance) => !applyFilter || isMatchingFilters(instance)).toList();
  }

  /// Performs initial load and restores user preferences.
  Future<void> firstLoad() async {
    _fieldToDisplay = getFieldsForTable();

    // restore last user choices for this view
    _sortByFieldIndex = preferenceController.getInt(
      getPreferenceKey(settingKeySortBy),
      0,
    );
    _sortAscending = preferenceController.getBool(
      getPreferenceKey(settingKeySortAscending),
      true,
    );
    _lastSelectedItemId = preferenceController.getInt(
      getPreferenceKey(settingKeySelectedListItemId),
      -1,
    );

    // Filters
    // load text filter
    _filterByText = preferenceController.getString(
      getPreferenceKey(settingKeyFilterText),
      '',
    );

    // load the column filters; saved ones that can no longer be read are dropped, so the view opens unfiltered
    final String filtersKey = getPreferenceKey(settingKeyFiltersColumns);
    try {
      _filterByFieldsValue = FieldFilters.fromJsonString(preferenceController.getString(filtersKey));
    } catch (error) {
      AppLogger.warning(
        module: 'money_objects_view',
        operation: 'firstLoad',
        message: 'Saved column filters could not be read and were dropped: $error',
        context: <String, Object?>{'preference': filtersKey},
      );
    }
    _filterCaption = preferenceController.getString(getPreferenceKey(settingKeyFilterCaption), '');
    _filtersOfCaption = _filtersSignature();

    _listIncludesClosedAccounts = preferenceController.includeClosedAccounts;
    list = getList();

    /// restore selection of items
    setSelectedItem(_lastSelectedItemId);
    firstLoadCompleted = true;
  }

  /// Calculates footer accumulators for the current list data.
  ///
  /// Recomputes only when the list instance or the data version changed, so
  /// unrelated rebuilds (selection, hover, scroll restore) stay cheap.
  void footerAccumulators() {
    _footerAccumulators.recomputeIfChanged(
      items: list,
      definitions: _fieldToDisplay.definitions,
      version: dataController.lastUpdateAsString,
    );
  }

  /// Allowed to be override by derived classes
  List<Widget> getActionsButtons(bool forSidePanelTransactions) {
    final List<Widget> widgets = <Widget>[];

    /// Info panel header
    if (forSidePanelTransactions) {
      if (PreferenceController.to.selectedSidePanelTabId == SidePanelSubViewEnum.transactions) {
        /// Add Transactions
        if (onAddTransaction != null) {
          widgets.add(buildAddTransactionsButton(onAddTransaction!));
        }

        /// Copy Info List
        widgets.add(
          buildCopyButton(
            onCopyListFromSidePanel,
            key: Constants.keyCopyListToClipboardHeaderSidePanel,
          ),
        );
      }
      if (PreferenceController.to.selectedSidePanelTabId == SidePanelSubViewEnum.details) {
        /// The Details tab's Edit, Delete and Copy act on the one selected item, as the card's buttons do on mobile.
        final T? selected = _selectedItemsByUniqueId.value.length == 1 ? getFirstSelectedItem() : null;
        if (selected != null) {
          widgets.addAll(
            buildMoneyObjectCardActions<T>(
              context,
              selected,
              onEdit: _onUserRequestToEdit,
              onDelete: _onUserRequestedToDelete,
            ),
          );
        }
      }
    }
    /// Main header
    else {
      /// only when there is one or more selection
      if (_selectedItemsByUniqueId.value.isNotEmpty) {
        ///  Edit
        widgets.add(
          buildEditButton(
            () => _onUserRequestToEdit(context, getSelectedItemsFromSelectedList(_selectedItemsByUniqueId.value)),
          ),
        );

        /// Delete
        widgets.add(
          buildDeleteButton(() {
            _onUserRequestedToDelete(
              context,
              getSelectedItemsFromSelectedList(_selectedItemsByUniqueId.value),
            );
          }),
        );

        /// Copy List
        widgets.add(buildCopyButton(onCopyListFromMainView, key: Constants.keyCopyListToClipboardHeaderMain));
      }
    }

    return widgets;
  }

  /// The plural name of the items the view lists.
  String getClassNamePlural();

  /// Allowed to be override by derived classes
  String getClassNameSingular() {
    return AppL10n.tr(AppTranslationKeys.item);
  }

  /// Allowed to be override by derived classes
  /// to be overridden by derived class
  /// Use the field FooterType to decide how to render the bottom button of each columns
  Widget getColumnFooterWidget(AnyField field) {
    return _footerAccumulators.buildWidget(field);
  }

  /// Override in your view
  List<String> getCurrencyChoices(
    SidePanelSubViewEnum subViewId,
    List<int> selectedItems,
  ) {
    keepUnused(subViewId, selectedItems);
    return <String>[];
  }

  /// What the view lists, shown under its title.
  String getDescription();

  /// Derived class will override to match column filters against more fields than the table shows, such as a
  /// hidden id column; null matches them against the table's fields.
  Fields<T>? getFieldsForColumnFilters() => null;

  /// The fields the view's table shows.
  Fields<T> getFieldsForTable();

  /// Returns the first selected item from the selected items list.
  T? getFirstSelectedItem() {
    return getFirstSelectedMoneyObject<T>(
      _selectedItemsByUniqueId.value,
      list,
    );
  }

  /// Returns the first selected item from a specific selected list.
  T? getFirstSelectedItemFromSelectedList(
    List<int> selectedList,
  ) {
    return getFirstSelectedMoneyObject<T>(selectedList, list);
  }

  /// Allowed to be override by derived classes: the Jump-to menu entries for the [selected] item of the main list.
  /// No Jump-to button is shown when empty.
  List<MenuEntry> getJumpToEntries(T selected) {
    keepUnused(selected);
    return <MenuEntry>[];
  }

  /// Returns the view's items, the deleted ones only when [includeDeleted], filtered when [applyFilter].
  List<T> getList({
    bool includeDeleted = false,
    bool applyFilter = true,
  });

  /// Returns preference key for the current view with given suffix.
  String getPreferenceKey(String suffix) {
    return viewId.getViewPreferenceId(suffix);
  }

  /// Returns list of selected data objects from selected list IDs.
  List<T> getSelectedItemsFromSelectedList(
    List<int> selectedList,
  ) {
    return getSelectedMoneyObjectsFromIds(selectedList, list);
  }

  /// Panels shown after the card of [selectedItem] in the side panel details; none by default.
  List<Widget> getSidePanelDetailsExtraPanels(T selectedItem) {
    keepUnused(selectedItem);
    return <Widget>[];
  }

  /// Returns what the view's side panel shows.
  SidePanelSupport getSidePanelSupport();

  /// Returns list of transactions for the side panel.
  List<DataObject> getSidePanelTransactions() {
    return <DataObject>[];
  }

  /// Builds side panel view details for the selected items; their actions are in the side panel's header.
  Widget getSidePanelViewDetails({required List<int> selectedIds}) {
    return _buildViewDetails(selectedIds: selectedIds, inSidePanel: true);
  }

  /// Returns the unique ID of the first selected item.
  int? getUniqueIdOfFirstSelectedItem() {
    return getFirstSelectedMoneyObjectId(_selectedItemsByUniqueId.value);
  }

  /// Returns true if the data instance matches current filters.
  bool isMatchingFilters(DataInterface instance) {
    return isMoneyObjectMatchingFilters(
      areFiltersOn: areFiltersOn(),
      fieldToDisplay: _fieldToDisplay,
      fieldsForColumnFilters: getFieldsForColumnFilters(),
      instance: instance,
      filterByText: _filterByText,
      filterByFieldsValue: _filterByFieldsValue,
    );
  }

  /// Copies the main view list to clipboard as CSV.
  void onCopyListFromMainView() {
    copyToClipboardAndInformUser(
      context,
      MoneyObjects.getCsvFromList(list, forSerialization: false),
    );
  }

  /// Copies the side panel list to clipboard as CSV.
  void onCopyListFromSidePanel() {
    final List<DataObject> listToCopy = getSidePanelTransactions();
    copyToClipboardAndInformUser(
      context,
      MoneyObjects.getCsvFromList(listToCopy, forSerialization: false),
    );
  }

  /// Opens column customization dialog for the specified field.
  void onCustomizeColumn(AnyField fieldDefinition) {
    final List<T> unfilteredList = getList(applyFilter: false);

    // unique values of the column, sorted and aligned like the column itself
    final (List<String> values, TextAlign textAlign) = switch (fieldDefinition.type) {
      FieldType.quantity => (collectUniqueNumericValues(unfilteredList, fieldDefinition), TextAlign.right),
      FieldType.date => (collectUniqueDateValues(unfilteredList, fieldDefinition), TextAlign.left),
      FieldType.widget => (collectUniqueWidgetValues(unfilteredList, fieldDefinition), TextAlign.left),
      FieldType.numeric ||
      FieldType.numericShorthand ||
      FieldType.percentage ||
      FieldType.amount ||
      FieldType.amountShorthand => (
        collectUniqueStringValues(unfilteredList, fieldDefinition)..sort(compareStringsAsAmount),
        TextAlign.right,
      ),
      FieldType.text || FieldType.dateRange || FieldType.toggle => (
        collectUniqueStringValues(unfilteredList, fieldDefinition)..sort(),
        TextAlign.left,
      ),
    };

    listOfValueSelected = <ValueSelection>[
      for (final String value in values)
        ValueSelection(name: value, isSelected: _filterByFieldsValue.isValueSelected(fieldDefinition.name, value)),
    ];
    final Widget content = ColumnFilterPanel(listOfUniqueInstances: listOfValueSelected, textAlign: textAlign);

    adaptiveScreenSizeDialog(
      context: context,
      title: AppL10n.tr(
        AppTranslationKeys.columnFilterName,
        params: <String, String>{'name': fieldDefinition.label},
      ),
      child: content,
      actionButtons: <Widget>[
        MyButton(
          text: AppL10n.tr(AppTranslationKeys.apply),
          onPressed: () {
            Navigator.of(context).pop(false);
            setState(() {
              final List<String> selectedValues = <String>[];

              for (final ValueSelection checkbox in listOfValueSelected) {
                if (checkbox.isSelected) {
                  selectedValues.add(checkbox.name);
                }
              }

              // replace this column's filter; none is needed when every value is selected
              _filterByFieldsValue.removeByFieldName(fieldDefinition.name);
              if (selectedValues.length != listOfValueSelected.length) {
                _filterByFieldsValue.add(
                  FieldFilter(
                    fieldName: fieldDefinition.name,
                    strings: selectedValues,
                  ),
                );
              }

              saveLastUserChoicesOfView();

              list = getList();
            });
          },
          isPrimary: true,
        ),
      ],
    );
  }

  /// Saves the current user choices and preferences for the view.
  void saveLastUserChoicesOfView() {
    // Persist users choice
    preferenceController.setInt(
      getPreferenceKey(settingKeySortBy),
      _sortByFieldIndex,
    );
    preferenceController.setBool(
      getPreferenceKey(settingKeySortAscending),
      _sortAscending,
    );
    preferenceController.setInt(
      getPreferenceKey(settingKeySelectedListItemId),
      getUniqueIdOfFirstSelectedItem() ?? -1,
    );
    preferenceController.setString(
      getPreferenceKey(settingKeyFilterText),
      _filterByText,
      true,
    );

    final String serializedColumnFilters = _filterByFieldsValue.isEmpty ? '' : _filterByFieldsValue.toJsonString();
    preferenceController.setString(
      getPreferenceKey(settingKeyFiltersColumns),
      serializedColumnFilters,
      true,
    );

    // The caption no longer describes the list once the user changed its filters.
    if (_filterCaption.isNotEmpty && _filtersSignature() != _filtersOfCaption) {
      _filterCaption = '';
      preferenceController.setString(getPreferenceKey(settingKeyFilterCaption), '', true);
    }
  }

  /// Ids of the items selected in the main list.
  List<int> get selectedIds => _selectedItemsByUniqueId.value;

  /// Sets the selected item by unique ID and updates UI state.
  void setSelectedItem(int uniqueId) {
    _lastSelectedItemId = uniqueId;

    // This will cause a UI update and the bottom details will get rendered if its expanded
    setState(() {
      //
      if (uniqueId == -1) {
        // clear
        _selectedItemsByUniqueId.value.clear();
      } else {
        if (!_selectedItemsByUniqueId.value.contains(uniqueId)) {
          // _selectedItemsByUniqueId.value = <int>[uniqueId];
          _selectedItemsByUniqueId.value.add(uniqueId);
        }
      }

      // persist the last selected item index
      preferenceController.setInt(
        getPreferenceKey(settingKeySelectedListItemId),
        _lastSelectedItemId,
      );
    });
  }

  /// Columns of the side panel "Transactions" list; views scoped to one payee leave the payee out.
  List<String> get sidePanelTransactionsColumns => sidePanelTransactionsColumnNames;

  /// Updates the list data and selects the specified item.
  void updateListAndSelect(int uniqueId) {
    setState(() {
      clearSelection();
      list = getList();
      firstLoadCompleted = true;
      setSelectedItem(uniqueId);
    });
  }

  /// Selects a pivot by index, refreshes the list, and clears current row selection.
  void updatePivotSelectionAndRefresh(
    List<bool> selectedPivot,
    int selectedIndex,
  ) {
    setState(() {
      for (int i = 0; i < selectedPivot.length; i++) {
        selectedPivot[i] = i == selectedIndex;
      }
      list = getList();
      clearSelection();
    });
  }

  /// Returns [getActionsButtons], followed on the main list by the Jump-to button built from [getJumpToEntries].
  List<Widget> _buildActionButtons(bool forSidePanelTransactions) {
    final List<Widget> widgets = getActionsButtons(forSidePanelTransactions);
    final T? selected = forSidePanelTransactions ? null : getFirstSelectedItem();
    if (selected != null) {
      final List<MenuEntry> entries = getJumpToEntries(selected);
      if (entries.isNotEmpty) {
        widgets.add(buildJumpToButton(entries));
      }
    }
    return widgets;
  }

  /// Builds the empty-state UI for this view.
  Widget _buildInformUserOfEmptyList(Key key) {
    return buildMoneyObjectsEmptyState(
      key: key,
      classNamePlural: getClassNamePlural(),
      areFiltersOn: areFiltersOn(),
      filterByText: _filterByText,
      filterByFieldsValue: _filterByFieldsValue,
      onClearFilters: _clearFiltersFromEmptyState,
      header: buildHeader(),
    );
  }

  /// Builds the loading state UI for this view.
  Widget _buildLoadingScreen() {
    return buildMoneyObjectsLoadingScreen(header: buildHeader());
  }

  /// Builds the details of the selected items: the card is titled and carries its own actions unless
  /// [inSidePanel], where the panel's header has them.
  Widget _buildViewDetails({required List<int> selectedIds, required bool inSidePanel}) {
    if (selectedIds.length > 1) {
      return CenterMessage(
        kind: CenterMessageKind.notice,
        message: AppL10n.tr(
          AppTranslationKeys.multipleSelectionCount,
          params: <String, String>{'count': selectedIds.length.toString()},
        ),
      );
    }

    final T? moneyObject = findObjectById(
      selectedIds.firstOrNull,
      list,
    );

    if (moneyObject == null) {
      return CenterMessage.noSelection(AppL10n.tr(AppTranslationKeys.noItemSelected));
    }

    final List<Widget> extraPanels = getSidePanelDetailsExtraPanels(moneyObject);
    // The fields fit the panel's height in as few columns as its width allows; any extra panels follow below them.
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final Widget card = MoneyObjectCard<T>(
          title: inSidePanel ? '' : getClassNameSingular(),
          moneyObject: moneyObject,
          onEdit: _onUserRequestToEdit,
          onDelete: _onUserRequestedToDelete,
          showActions: !inSidePanel,
          visibleHeight: constraints.maxHeight,
        );
        return SingleChildScrollView(
          key: Key('detail_panel_${moneyObject.uniqueId}'),
          child: extraPanels.isEmpty
              ? card
              : Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    runSpacing: SizeForPadding.massive,
                    spacing: SizeForPadding.massive,
                    children: <Widget>[card, ...extraPanels],
                  ),
                ),
        );
      },
    );
  }

  /// Changes sort order based on the tapped column and persists the choice.
  void _changeListSortOrder(int columnNumber) {
    setState(() {
      _sortAscending = sortAscendingAfterColumnTap(columnNumber, _sortByFieldIndex, _sortAscending);
      _sortByFieldIndex = columnNumber;

      // Persist users choice
      saveLastUserChoicesOfView();
    });
  }

  /// Clears filters from empty-state UI action and refreshes the list.
  void _clearFiltersFromEmptyState() {
    setState(() {
      _resetFiltersAndGetList();
    });
  }

  /// Returns the text and column filters as one string, to tell whether they changed.
  String _filtersSignature() => '$_filterByText\n${_filterByFieldsValue.toJsonString()}';

  /// Updates the free-text filter and refreshes the list.
  void _onFilterTextChanged(String text) {
    setState(() {
      _filterByText = text.toLowerCase();
      saveLastUserChoicesOfView();
      list = getList();
    });
  }

  /// Handles taps on list items on mobile by showing a details dialog.
  void _onItemTap(BuildContext context, int uniqueId) {
    if (isPlatformMobile()) {
      adaptiveScreenSizeDialog(
        context: context,
        title: '${getClassNameSingular()} #${uniqueId + 1}',
        actionButtons: <Widget>[],
        child: _buildViewDetails(selectedIds: <int>[uniqueId], inSidePanel: false),
      );
    }
  }

  /// Opens the edit dialog on [moneyObjects], from the header Edit button or the details card;
  /// Apply then passes them to [onEditApplied].
  void _onUserRequestToEdit(
    BuildContext _,
    List<T> moneyObjects,
  ) {
    myShowDialogAndActionsForMoneyObjects(
      title: moneyObjects.length == 1 ? getClassNameSingular() : getClassNamePlural(),
      moneyObjects: moneyObjects,
      onApplyChange: () => onEditApplied?.call(moneyObjects),
    );
  }

  /// Handles the user's request to delete the selected objects.
  void _onUserRequestedToDelete(
    BuildContext context,
    List<T> moneyObjects,
  ) {
    confirmAndDeleteMoneyObjects(
      context: context,
      moneyObjects: moneyObjects,
      nameSingular: getClassNameSingular(),
      namePlural: getClassNamePlural(),
    );
  }

  /// Reloads [list] when the user changed whether closed accounts are shown since it was loaded.
  void _reloadListIfClosedAccountsChoiceChanged() {
    final bool includeClosedAccounts = preferenceController.includeClosedAccounts;
    if (firstLoadCompleted && includeClosedAccounts != _listIncludesClosedAccounts) {
      _listIncludesClosedAccounts = includeClosedAccounts;
      list = getList();
    }
  }

  /// Clears active filters, persists choices, and refreshes the list.
  void _resetFiltersAndGetList() {
    _filterByText = '';
    _filterByFieldsValue.clear();

    saveLastUserChoicesOfView();
    list = getList();
  }
}
