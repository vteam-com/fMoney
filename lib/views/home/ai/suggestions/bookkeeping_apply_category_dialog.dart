import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/presentation/entity_widgets/category_widgets_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pickers/category_picker_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Shows the category [count] transactions of [suggestion] would get and lets the user pick another one; returns
/// the chosen category of [data], or null when the user cancels. The caller makes the edit.
Future<Category?> showApplyCategoryDialog(
  BuildContext context,
  BookkeepingSuggestion suggestion,
  int count,
  DataAbstract data,
) async {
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
      data: data,
    ),
    actionButtons: <Widget>[
      MyButton(
        text: AppL10n.tr(AppTranslationKeys.assistantApplyCategory),
        isPrimary: true,
        onPressed: () {
          chosen = data.getCategoryByName(chosenName.value);
          if (chosen != null) {
            Navigator.pop(context);
          }
        },
      ),
    ],
  );
  // The chooser disposes the choice once the dialog has fully gone
  return chosen;
}

/// Category picker for [showApplyCategoryDialog], with the chosen category shown in its color below it. It owns its
/// choice and disposes it when it goes, after the dialog's closing animation.
class ApplyCategoryChooser extends StatefulWidget {
  /// Creates the chooser over the categories of [data]; the chosen category's full name lives in [chosenName], which
  /// it disposes.
  const ApplyCategoryChooser({super.key, required this.question, required this.chosenName, required this.data});

  /// Full name of the chosen category.
  final ValueNotifier<String> chosenName;

  /// The data the categories are picked from.
  final DataAbstract data;

  /// What the dialog does.
  final String question;
  @override
  State<ApplyCategoryChooser> createState() => _ApplyCategoryChooserState();
}

/// State of [ApplyCategoryChooser]: disposes its choice once the dialog has gone.
class _ApplyCategoryChooserState extends State<ApplyCategoryChooser> {
  @override
  void dispose() {
    widget.chosenName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ValueNotifier<String> chosenName = widget.chosenName;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.question),
        gapHuge(),
        pickerCategory(
          categoryNames: widget.data.getCategoriesAsStrings(),
          selectedName: chosenName.value,
          onSelected: (String? name) => chosenName.value = name ?? '',
        ),
        gapHuge(),
        ValueListenableBuilder<String>(
          valueListenable: chosenName,
          builder: (BuildContext context, String name, Widget? _) {
            final Category? category = widget.data.getCategoryByName(name);
            return category == null
                ? Text('?', style: getTextTheme(context).bodyLarge)
                : buildCategoryColorAndNameWidget(category);
          },
        ),
      ],
    );
  }
}
