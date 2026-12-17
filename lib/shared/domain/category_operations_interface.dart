import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/data_object_model.dart';

/// Category lookups and maintenance, typed by the category entity [C] so this file never imports an entity.
abstract class CategoryOperations<C extends DataObject> {
  /// Returns the name of a category by ID.
  String getCategoryNameFromId(int id);

  /// Returns a category by ID.
  C? getCategory(int id);

  /// Returns the category with the full [name], such as `House:Bills`, or null when there is none.
  C? getCategoryByName(String name);

  /// Returns all categories as strings.
  List<String> getCategoriesAsStrings();

  /// Returns a category ID from its name; null if no category has that name.
  int? getCategoryIdFromName(String name);

  /// Returns true if the category is an expense type.
  bool isCategoryExpense(int id);

  /// Returns true if the category is an income type.
  bool isCategoryIncome(int id);

  /// Returns all category tree IDs.
  List<int> getCategoryTreeIds(int categoryId);

  /// Returns the parent of [category], its grandparent and so on up to the top-level category.
  List<C> getCategoryAncestors(C category);

  /// Appends a new category.
  void appendNewCategory(C category);

  /// Returns the categories that are not deleted.
  Iterable<C> getCategories();

  /// Returns the category with the full [name], such as `House:Bills`, creating it and its missing parents;
  /// each one created gets the type [overrideTypeOfParent] when given, else the type of its parent.
  C ensureCategoryExists({required String name, CategoryType? overrideTypeOfParent});

  /// Moves [category] under [newParent]; returns false, changing nothing, when that would create a cycle.
  bool reparentCategory(C category, C newParent);

  /// Re-points everything that uses [source] to [target], then deletes [source]; returns false, changing nothing,
  /// when [target] is [source] or one of its subcategories.
  bool mergeCategoryInto(C source, C target);

  /// Returns whether [id] is the Split category; only finds it, never creates it.
  bool isSplitCategoryId(int id);

  /// Returns how many of [payeeId]'s non-transfer transactions use each category, most used first.
  Map<int, int> getCategoryCountsForPayee(int payeeId);

  /// Returns the category a blank transaction of [payeeId] inherits: the one category every categorized
  /// transaction of that payee uses, or null when they use none or several.
  int? getInheritedCategoryIdForPayee(int payeeId);
}
