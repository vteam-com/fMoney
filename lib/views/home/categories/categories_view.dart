import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transactions_collection.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/panels/charts/breakdown_chart.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/views/panels/charts/transaction_timeline_chart.dart';
import 'package:money/views/panels/dialogs/merge_categories_dialog.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/views/panels/list/add_new_item_button_mixin.dart';
import 'package:money/views/panels/list/money_objects_view.dart';
import 'package:money/views/panels/list/side_panel_lists_helper.dart';
import 'package:money/views/panels/list/transactions_list_view.dart';
import 'package:money/views/panels/list/view_pivot_model.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

const double _zeroDouble = 0.0;
const int _chartMaxItems = 10;

/// Pivot toggles in order, each filtering on the category types it lists (all when empty).
const List<ViewPivot<List<CategoryType>>> _pivots = <ViewPivot<List<CategoryType>>>[
  ViewPivot<List<CategoryType>>(
    key: Key('key_toggle_show_none'),
    labelKey: AppTranslationKeys.noneLabel,
    filter: <CategoryType>[CategoryType.none],
  ),
  ViewPivot<List<CategoryType>>(
    key: Key('key_toggle_show_expenses'),
    labelKey: AppTranslationKeys.expenseLabel,
    filter: <CategoryType>[CategoryType.expense, CategoryType.recurringExpense],
  ),
  ViewPivot<List<CategoryType>>(
    key: Key('key_toggle_show_income'),
    labelKey: AppTranslationKeys.incomeLabel,
    filter: <CategoryType>[CategoryType.income],
  ),
  ViewPivot<List<CategoryType>>(
    key: Key('key_toggle_show_saving'),
    labelKey: AppTranslationKeys.savingLabel,
    filter: <CategoryType>[CategoryType.saving],
  ),
  ViewPivot<List<CategoryType>>(
    key: Key('key_toggle_show_investments'),
    labelKey: AppTranslationKeys.investment,
    filter: <CategoryType>[CategoryType.investment],
  ),
  ViewPivot<List<CategoryType>>(
    key: Key('key_toggle_show_all'),
    labelKey: AppTranslationKeys.allLabel,
    filter: <CategoryType>[],
  ),
];

/// Represents view categories.
class ViewCategories extends ViewForMoneyObjects {
  const ViewCategories({super.key});

  @override
  State<ViewForMoneyObjects> createState() => _ViewCategoriesState();
}

class _ViewCategoriesState extends ViewForMoneyObjectsState<Category> with AddNewItemButtonMixin<Category> {
  _ViewCategoriesState() {
    viewId = ViewId.viewCategories;
    selectedPivotIndex = _pivots.length - 1;
  }

  @override
  String get addNewItemTooltip => AppL10n.tr(AppTranslationKeys.addNewCategory);

  /// Creates a category under the selected one, if any.
  @override
  Category createNewItem() {
    final Category? currentSelectedCategory = getFirstSelectedItem();
    return Data().categories.addNewCategory(parentId: currentSelectedCategory?.uniqueId ?? -1);
  }

  @override
  Widget buildHeader([Widget? child]) {
    return super.buildHeader(_buildToggles());
  }

  /// add more top level action buttons
  @override
  List<Widget> getActionsButtons(bool forSidePanelTransactions) {
    final List<Widget> list = super.getActionsButtons(forSidePanelTransactions);
    if (!forSidePanelTransactions) {
      /// Merge
      final Category? category = getFirstSelectedItem();
      if (category != null) {
        list.add(
          buildMergeButton(() {
            // let the user pick another Category and move the transactions of the current selected Category to the destination
            adaptiveScreenSizeDialog(
              context: context,
              title: AppL10n.tr(AppTranslationKeys.moveCategory),
              captionForClose: AppL10n.tr(AppTranslationKeys.cancel), // this will hide the close button
              child: MergeCategoriesTransactionsDialog(
                categoryToMove: category,
                data: Data(),
              ),
            );
          }),
        );
      }
    }
    return list;
  }

  @override
  List<MenuEntry> getJumpToEntries(Category selected) => <MenuEntry>[
    MenuEntry.toTransactionsOfCategory(category: selected),
  ];

  @override
  String getClassNamePlural() {
    return AppL10n.tr(AppTranslationKeys.categories);
  }

  @override
  String getClassNameSingular() {
    return AppL10n.tr(AppTranslationKeys.category);
  }

  @override
  String getDescription() {
    return AppL10n.tr(AppTranslationKeys.categoriesDescription);
  }

  @override
  Fields<Category> getFieldsForTable() {
    return Category.fieldsForColumnView;
  }

  @override
  List<Category> getList({
    bool includeDeleted = false,
    bool applyFilter = true,
  }) {
    final List<CategoryType> filterType = _getSelectedCategoryType();
    return filterList(
      Data().categories
          .iterableList(includeDeleted: includeDeleted)
          .where((Category instance) => filterType.isEmpty || filterType.contains(instance.fieldType.value)),
      applyFilter: applyFilter,
    );
  }

  @override
  SidePanelSupport getSidePanelSupport() {
    return SidePanelSupport(
      onDetails: getSidePanelViewDetails,
      onChart: _getSubViewContentForChart,
      chartOffersViewAs: (List<int> _) => true,
      onTransactions: getSidePanelViewTransactions,
    );
  }

  /// Builds the horizontal toggle row used to filter categories by type, each with the sum of its categories.
  Widget _buildToggles() {
    return buildPivotRow(
      pivots: _pivots,
      totalOf: (List<CategoryType> types) => getAmountAsStringUsingCurrency(_getTotalBalanceOfCategories(types)),
    );
  }

  /// Returns the category types listed by the selected pivot toggle; all when empty.
  List<CategoryType> _getSelectedCategoryType() => _pivots[selectedPivotIndex].filter;

  /// Sums the categories of [types] (all when empty) matching the view filters.
  double _getTotalBalanceOfCategories(List<CategoryType> types) {
    double total = _zeroDouble;
    for (final Category category in Data().categories.iterableList()) {
      if ((types.isEmpty || types.contains(category.fieldType.value)) && isMatchingFilters(category)) {
        total += category.fieldSum.value.asDouble();
      }
    }
    return total;
  }

  /// Returns transactions whose categories fall within the selected category subtree.
  List<Transaction> _getTransactionsFromSelectedIds(
    List<int> selectedIds,
  ) {
    final Category? category = getFirstSelectedItemFromSelectedList(selectedIds);
    if (category != null) {
      final List<int> listOfDescendentCategories = Data().categories.getTreeIds(category.uniqueId);
      return getTransactions(
        flattenSplits: true,
        filter: (Transaction transaction) => listOfDescendentCategories.contains(transaction.fieldCategoryId.value),
      );
    }
    return <Transaction>[];
  }

  /// Details panels Chart panel for Categories
  Widget _getSubViewContentForChart({
    required List<int> selectedIds,
    required bool showAsNativeCurrency,
  }) {
    keepUnused(showAsNativeCurrency);
    if (selectedIds.isEmpty) {
      // The Split and the transfers to deleted accounts are bookkeeping, not spending
      final Iterable<Category> categories = getList().where(
        (Category item) =>
            !Data().categories.isSplitCategoryId(item.uniqueId) &&
            !Data().categories.isTransferToDeletedAccountId(item.uniqueId),
      );
      final List<PairXYY> listChart = sumAmountsByName(
        categories,
        (Category item) => Data().categories.getTopAncestor(item).fieldName.value,
        (Category item) => item.fieldSum.value.asDouble(),
      );

      return BreakdownChart(
        key: Key(selectedIds.toString()),
        list: listChart,
        maxBars: _chartMaxItems,
      );
    } else {
      // A category with subcategories splits by subcategory, a leaf by payee
      final List<Transaction> transactions = _getTransactionsFromSelectedIds(selectedIds);
      final bool hasSubcategories = Data().categories.getTreeIds(selectedIds.first).length > 1;
      return BreakdownChart(
        key: Key(selectedIds.toString()),
        list: sumByName(
          transactions,
          (Transaction t) => hasSubcategories ? t.categoryName : t.getPayeeOrTransferCaption(),
        ),
        barChart: TransactionTimelineChart(transactions: transactions),
      );
    }
  }

  @override
  List<DataObject> getSidePanelTransactions() {
    final int? firstSelectedId = getUniqueIdOfFirstSelectedItem();
    return _getTransactionsFromSelectedIds(
      firstSelectedId == null ? <int>[] : <int>[firstSelectedId],
    );
  }
}
