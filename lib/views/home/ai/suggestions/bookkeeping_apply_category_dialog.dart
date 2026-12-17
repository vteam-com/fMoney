import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/presentation/dialogs/pick_category_dialog.dart';

/// Shows the category [count] transactions of [suggestion] would get and lets the user pick another one; returns
/// the chosen category of [data], or null when the user cancels. The caller makes the edit.
Future<Category?> showApplyCategoryDialog(
  BuildContext context,
  BookkeepingSuggestion suggestion,
  int count,
  DataAbstract data,
) {
  final String title = AppL10n.tr(AppTranslationKeys.assistantApplyCategory);
  return showPickCategoryDialog(
    context,
    title: title,
    applyCaption: title,
    data: data,
    question: AppL10n.tr(
      AppTranslationKeys.assistantApplyCategoryQuestion,
      params: <String, String>{'count': '$count'},
    ),
    initial: suggestion.suggestedCategory,
    showChosen: true,
  );
}
