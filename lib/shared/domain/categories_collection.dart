// ignore: fcheck_dead_code
import 'package:collection/collection.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/transactions_collection.dart';

/// Represents categories.
class Categories extends MoneyObjects<Category> with NamedMoneyObjects<Category> {
  Categories() {
    collectionName = SharedDomainStrings.domainString028;
  }
  late DataAbstract data;

  Category? _split;

  /// Clears all categories and forgets the cached Split category so another file gets its own.
  @override
  void clear() {
    super.clear();
    _split = null;
  }

  @override
  Category instanceFromJson(MyJson json) {
    return Category.fromJson(json, data);
  }

  @override
  String nameOf(Category item) => item.fieldName.value;

  @override
  void onAllDataLoaded() {
    // reset to zero all counters and sums
    for (final Category category in iterableList()) {
      category.fieldTransactionCount.value = 0;
      category.fieldSum.value.setAmount(0);

      category.fieldTransactionCountRollup.value = 0;
      category.fieldSumRollup.value.setAmount(0);
    }

    // first tally the direct category transactions
    for (final Transaction t in data.getTransactions().cast<Transaction>()) {
      final Category? item = get(t.fieldCategoryId.value);
      if (item != null) {
        item.fieldTransactionCount.value++;
        item.fieldSum.value += t.fieldAmount.value.asDouble();
        item.fieldTransactionCountRollup.value++;
        item.fieldSumRollup.value += t.fieldAmount.value.asDouble();

        for (final Category ancestorCategory in ancestorsOf(item)) {
          ancestorCategory.fieldTransactionCountRollup.value++;
          ancestorCategory.fieldSumRollup.value += t.fieldAmount.value;
        }
      }
    }
  }

  /// Add a new Category ensure that the name is unique under the parent or root
  Category addNewCategory({
    int parentId = -1,
    String name = SharedDomainStrings.domainString089,
    CategoryType? type,
    String color = '',
    String description = '',
  }) {
    assert(
      name.contains(':') && parentId == -1 || !name.contains(':'),
      SharedDomainStrings.domainString130,
    );

    final dynamic parent = data.getCategory(parentId);

    if (parent == null && name.contains(':')) {
      return ensureAncestorExist(name: name, overrideTypeOfParent: type);
    }

    // find next available name
    final String prefixName = parent == null ? name : '${parent.fieldName.value}:$name';
    String nextAvailableName = prefixName;
    int next = 1;
    while (getByName(nextAvailableName) != null) {
      // already taken
      nextAvailableName = '$prefixName $next';
      // the the next one
      next++;
    }

    CategoryType typeToUse = type ?? CategoryType.none;

    if (type == null && parent != null) {
      typeToUse = (parent as dynamic).fieldType.value as CategoryType;
    }

    // add a new Category
    final Category category = Category(
      id: -1,
      parentId: parentId,
      name: nextAvailableName,
      type: typeToUse,
      color: color,
      description: description,
      data: data,
    );

    data.appendNewCategory(category);

    return category;
  }

  /// Appends a new category with required fields; optionally fires notification.
  Category appendNewCategory({
    required int parentId,
    required String name,
    required CategoryType type,
    bool fireNotification = false,
  }) {
    final Category category = Category(
      id: -1,
      parentId: parentId,
      name: name,
      type: type,
      data: data,
    );

    appendNewMoneyObject(category, fireNotification: fireNotification);
    return category;
  }

  /// Ensures ancestor categories exist for a colon-separated [name]; creates missing ones.
  Category ensureAncestorExist({
    required String name,
    CategoryType? overrideTypeOfParent,
  }) {
    final List<String> categoryNameParts = name.split(':');

    int parentCategoryId = -1;
    String cumulativeCategoryName = '';

    for (final String part in categoryNameParts) {
      cumulativeCategoryName = cumulativeCategoryName.isEmpty ? part : '$cumulativeCategoryName:$part';

      CategoryType typeToUse = CategoryType.none;
      if (overrideTypeOfParent == null) {
        if (parentCategoryId != -1) {
          // try to get the parent type
          typeToUse = get(parentCategoryId)!.fieldType.value;
        }
      } else {
        typeToUse = overrideTypeOfParent;
      }
      Category? category = getByName(cumulativeCategoryName);
      category ??= appendNewCategory(
        parentId: parentCategoryId,
        name: cumulativeCategoryName,
        type: typeToUse,
      );
      parentCategoryId = category.uniqueId;
    }
    return getByName(name)!;
  }

  /// Returns all expense categories.
  List<Category> getAllExpenseCategories() {
    return iterableList().where((Category category) => category.isExpense).toList();
  }

  /// Returns all income categories.
  List<Category> getAllIncomeCategories() {
    return iterableList().where((Category category) => category.isIncome).toList();
  }

  /// Returns the ID for a category by name; -1 if not found.
  int? getIdByName(String name) {
    return getByName(name)?.uniqueId ?? -1;
  }

  /// Returns all category names as strings.
  List<String> getCategoriesAsStrings() {
    return this.getListSorted().map((Category element) => element.fieldName.value).toList();
  }

  /// Returns direct child categories of the given [parentId].
  List<Category> getCategoriesWithThisParent(int parentId) {
    final List<Category> list = <Category>[];
    for (final Category item in iterableList()) {
      if (item.fieldParentId.value == parentId) {
        list.add(item);
      }
    }
    return list;
  }

  /// Gets the category name for the given [id], showing the Split category as a marker.
  ///
  /// Only finds the Split category, never creates it, so naming a category has no side effect.
  @override
  String getNameFromId(int id) {
    if (isSplitCategoryId(id)) {
      return SharedDomainStrings.domainString008;
    }
    return super.getNameFromId(id);
  }

  /// Returns whether [id] is the special SharedDomainStrings.domainString126 category; only finds it, never creates it.
  bool isSplitCategoryId(int id) {
    final Category? split = _split ??= getByName(SharedDomainStrings.domainString126);
    return split != null && split.uniqueId == id;
  }

  /// Gets or creates a category by [name] and [type]; restores if deleted.
  Category getOrCreate(String name, CategoryType type) {
    Category? category = getByName(name);

    if (category == null) {
      category = ensureAncestorExist(name: name, overrideTypeOfParent: type);
    } else {
      if (category.isDeleted) {
        category.mutation = MutationType.none; // Bring it back to life
      }
    }

    return category;
  }

  /// Walks up the hierarchy to return the top-level ancestor category.
  Category getTopAncestor(Category category) {
    return ancestorsOf(category).lastOrNull ?? category;
  }

  /// Returns [rootIdToStartFrom] followed by the ids of its live descendants; empty for the unset id.
  List<int> getTreeIds(int rootIdToStartFrom) {
    if (rootIdToStartFrom == -1) {
      return <int>[];
    }
    return <int>[rootIdToStartFrom, ...descendantIdsOf(rootIdToStartFrom)];
  }

  /// Returns the parent of [category], its grandparent and so on up to the top-level category.
  ///
  /// Stops at a parent already seen, should the stored hierarchy contain a loop.
  List<Category> ancestorsOf(Category category) {
    final List<Category> ancestors = <Category>[];
    final Set<int> visited = <int>{category.uniqueId};
    Category? parent = get(category.fieldParentId.value);
    while (parent != null && visited.add(parent.uniqueId)) {
      ancestors.add(parent);
      parent = get(parent.fieldParentId.value);
    }
    return ancestors;
  }

  /// Returns the ids of the live categories below [categoryId], each parent before its children.
  ///
  /// Deleted categories, and so the branches under them, are left out; each id is listed once,
  /// should the stored hierarchy contain a loop.
  List<int> descendantIdsOf(int categoryId) {
    final Map<int, List<int>> childIdsByParentId = <int, List<int>>{};
    for (final Category category in iterableList()) {
      (childIdsByParentId[category.fieldParentId.value] ??= <int>[]).add(category.uniqueId);
    }
    final List<int> treeIds = <int>[categoryId];
    final Set<int> visited = <int>{categoryId};
    for (int index = 0; index < treeIds.length; index++) {
      for (final int childId in childIdsByParentId[treeIds[index]] ?? const <int>[]) {
        if (visited.add(childId)) {
          treeIds.add(childId);
        }
      }
    }
    return treeIds.sublist(1);
  }

  /// Gets or creates the SharedDomainStrings.domainString123 income category.
  Category get interestEarned {
    return getOrCreate(SharedDomainStrings.domainString123, CategoryType.income);
  }

  /// Gets or creates the SharedDomainStrings.domainString062 expense category.
  Category get investmentBonds {
    return getOrCreate(SharedDomainStrings.domainString062, CategoryType.expense);
  }

  /// Gets or creates the SharedDomainStrings.domainString063 income category.
  Category get investmentCredit {
    return getOrCreate(SharedDomainStrings.domainString063, CategoryType.income);
  }

  /// Gets or creates the SharedDomainStrings.domainString064 expense category.
  Category get investmentDebit {
    return getOrCreate(SharedDomainStrings.domainString064, CategoryType.expense);
  }

  /// Gets or creates the SharedDomainStrings.domainString065 income category.
  Category get investmentDividends {
    return getOrCreate(SharedDomainStrings.domainString065, CategoryType.income);
  }

  /// Gets or creates the SharedDomainStrings.domainString066 expense category.
  Category get investmentFees {
    return getOrCreate(SharedDomainStrings.domainString066, CategoryType.expense);
  }

  /// Gets or creates the SharedDomainStrings.domainString067 income category.
  Category get investmentInterest {
    return getOrCreate(SharedDomainStrings.domainString067, CategoryType.income);
  }

  /// Gets or creates the SharedDomainStrings.domainString068 income category.
  Category get investmentLongTermCapitalGainsDistribution {
    return getOrCreate(
      SharedDomainStrings.domainString068,
      CategoryType.income,
    );
  }

  /// Gets or creates the SharedDomainStrings.domainString069 expense category.
  Category get investmentMiscellaneous {
    return getOrCreate(SharedDomainStrings.domainString069, CategoryType.expense);
  }

  /// Gets or creates the SharedDomainStrings.domainString070 expense category.
  Category get investmentMutualFunds {
    return getOrCreate(SharedDomainStrings.domainString070, CategoryType.expense);
  }

  /// Gets or creates the SharedDomainStrings.domainString071 expense category.
  Category get investmentOptions {
    return getOrCreate(SharedDomainStrings.domainString071, CategoryType.expense);
  }

  /// Gets or creates the SharedDomainStrings.domainString072 expense category.
  Category get investmentOther {
    return getOrCreate(SharedDomainStrings.domainString072, CategoryType.expense);
  }

  /// Gets or creates the SharedDomainStrings.domainString073 category.
  Category get investmentReinvest {
    return getOrCreate(SharedDomainStrings.domainString073, CategoryType.none);
  }

  /// Gets or creates the SharedDomainStrings.domainString074 income category.
  Category get investmentShortTermCapitalGainsDistribution {
    return getOrCreate(
      SharedDomainStrings.domainString074,
      CategoryType.income,
    );
  }

  /// Gets or creates the SharedDomainStrings.domainString075 expense category.
  Category get investmentStocks {
    return getOrCreate(SharedDomainStrings.domainString075, CategoryType.expense);
  }

  /// Gets or creates the SharedDomainStrings.domainString076 category.
  Category get investmentTransfer {
    return getOrCreate(SharedDomainStrings.domainString076, CategoryType.none);
  }

  /// Returns `true` if the category with [categoryId] is an expense category.
  bool isCategoryAnExpense(int categoryId) => get(categoryId)?.isExpense ?? false;

  /// Returns `true` if the category with [categoryId] is an income category.
  bool isCategoryAnIncome(int categoryId) => get(categoryId)?.isIncome ?? false;

  /// Returns true when [category] is [ancestor] itself or sits anywhere below it.
  bool isSameOrDescendantOf(Category category, Category ancestor) {
    return category.uniqueId == ancestor.uniqueId ||
        ancestorsOf(category).any((Category item) => item.uniqueId == ancestor.uniqueId);
  }

  /// Moves [categoryToReparent] under [newParentCategory] and updates descendants' names.
  ///
  /// Returns false, changing nothing, when [newParentCategory] is [categoryToReparent] itself
  /// or one of its descendants, since that would create a cycle.
  bool reparentCategory(
    Category categoryToReparent,
    Category newParentCategory,
  ) {
    if (isSameOrDescendantOf(newParentCategory, categoryToReparent)) {
      return false;
    }
    categoryToReparent.stashValueBeforeEditing();
    categoryToReparent.fieldParentId.value = newParentCategory.uniqueId;

    final List<int> descendants = getTreeIds(categoryToReparent.uniqueId);
    for (final int id in descendants) {
      final Category? category = get(id);
      if (category != null) {
        category.updateNameBaseOnParent();
      }
    }

    this.data.updateAll();
    return true;
  }

  /// Gets or creates the SharedDomainStrings.domainString139 expense category.
  Category get salesTax {
    return getOrCreate(SharedDomainStrings.domainString139, CategoryType.expense);
  }

  /// Gets or creates the SharedDomainStrings.domainString122 income category.
  Category get savings {
    return getOrCreate(SharedDomainStrings.domainString122, CategoryType.income);
  }

  /// Gets or creates the special SharedDomainStrings.domainString126 category (cached).
  Category get split {
    // ignore: prefer_conditional_assignment
    if (_split == null) {
      _split = getOrCreate(SharedDomainStrings.domainString126, CategoryType.none);
    }
    return _split!;
  }

  /// Returns the unique ID of the special SharedDomainStrings.domainString126 category.
  int splitCategoryId() {
    return split.uniqueId;
  }

  /// Gets or creates the special SharedDomainStrings.domainString144 category.
  Category get transfer {
    return getOrCreate(SharedDomainStrings.domainString144, CategoryType.none);
  }

  /// Gets or creates the SharedDomainStrings.domainString154 category.
  Category get transferFromDeletedAccount {
    return getOrCreate(SharedDomainStrings.domainString154, CategoryType.none);
  }

  /// Gets or creates the SharedDomainStrings.domainString155 category.
  Category get transferToDeletedAccount {
    return getOrCreate(SharedDomainStrings.domainString155, CategoryType.none);
  }

  /// Gets or creates the SharedDomainStrings.domainString147 category.
  Category get unassignedSplit {
    return getOrCreate(SharedDomainStrings.domainString147, CategoryType.none);
  }

  /// Gets or creates the SharedDomainStrings.domainString150 category.
  Category get unknown {
    return getOrCreate(SharedDomainStrings.domainString150, CategoryType.none);
  }
}
