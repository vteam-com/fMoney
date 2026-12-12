import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/entity_widgets/category_widgets_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pickers/category_picker_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Shows the category [count] transactions of [suggestion] would get and lets the user pick another one; returns
/// the chosen category, or null when the user cancels. The caller makes the edit.
Future<Category?> showApplyCategoryDialog(BuildContext context, BookkeepingSuggestion suggestion, int count) async {
  final ValueNotifier<String> chosenName = ValueNotifier<String>(suggestion.suggestedCategory?.fieldName.value ?? '');
  Category? chosen;
  await adaptiveScreenSizeDialog(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.assistantApplyCategory),
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    child: ApplyCategoryChooser(
      question: AppL10n.tr(
        AppTranslationKeys.assistantApplyCategoryQuestion,
        params: <String, String>{'count': '$count'},
      ),
      chosenName: chosenName,
    ),
    actionButtons: <Widget>[
      MyButton(
        text: AppL10n.tr(AppTranslationKeys.assistantApplyCategory),
        isPrimary: true,
        onPressed: () {
          chosen = Data().categories.getByName(chosenName.value);
          if (chosen != null) {
            Navigator.pop(context);
          }
        },
      ),
    ],
  );
  chosenName.dispose();
  return chosen;
}

/// Category picker for [showApplyCategoryDialog], with the chosen category shown in its color below it.
class ApplyCategoryChooser extends StatelessWidget {
  /// Creates the chooser; the chosen category's full name lives in [chosenName].
  const ApplyCategoryChooser({super.key, required this.question, required this.chosenName});

  /// Full name of the chosen category.
  final ValueNotifier<String> chosenName;

  /// What the dialog does.
  final String question;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(question),
        gapHuge(),
        pickerCategory(
          categoryNames: Data().getCategoriesAsStrings(),
          selectedName: chosenName.value,
          onSelected: (String? name) => chosenName.value = name ?? '',
        ),
        gapHuge(),
        ValueListenableBuilder<String>(
          valueListenable: chosenName,
          builder: (BuildContext context, String name, Widget? _) {
            final Category? category = Data().categories.getByName(name);
            return category == null
                ? Text('?', style: getTextTheme(context).bodyLarge)
                : buildCategoryColorAndNameWidget(category);
          },
        ),
      ],
    );
  }
}
