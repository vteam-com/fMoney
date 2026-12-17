import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/category_operations_interface.dart';
import 'package:money/shared/presentation/entity_widgets/category_widgets_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pickers/category_picker_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Asks for one of [data]'s categories in a dialog titled [title], starting on [initial]: [question] says what the
/// dialog does, [suggestions] are category names offered as one-tap chips, and [showChosen] shows the chosen
/// category in its color below the picker. [applyCaption] (Apply by default) names the button that closes the
/// dialog with the chosen category; completes with null when the user cancels or the text names no category.
Future<Category?> showPickCategoryDialog(
  BuildContext context, {
  required String title,
  required CategoryOperations<Category> data,
  String? question,
  Category? initial,
  List<String> suggestions = const <String>[],
  bool showChosen = false,
  String? applyCaption,
}) async {
  final ValueNotifier<Category?> chosen = ValueNotifier<Category?>(initial);
  Category? applied;
  await adaptiveScreenSizeDialog(
    context: context,
    title: title,
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    child: PickCategoryChooser(
      data: data,
      chosen: chosen,
      question: question,
      suggestions: suggestions,
      showChosen: showChosen,
    ),
    actionButtons: <Widget>[
      MyButton(
        text: applyCaption ?? AppL10n.tr(AppTranslationKeys.apply),
        isPrimary: true,
        onPressed: () {
          applied = chosen.value;
          Navigator.pop(context);
        },
      ),
    ],
  );
  // The chooser disposes the choice once the dialog has fully gone
  return applied;
}

/// The content of [showPickCategoryDialog]: a category picker with optional question, suggestion chips and the
/// chosen category in its color. It owns its choice and disposes it when it goes, after the dialog's closing
/// animation.
class PickCategoryChooser extends StatefulWidget {
  /// Creates the chooser over the categories of [data]; the chosen category lives in [chosen], which it disposes.
  const PickCategoryChooser({
    super.key,
    required this.data,
    required this.chosen,
    this.question,
    this.suggestions = const <String>[],
    this.showChosen = false,
  });

  /// The chosen category, null while the text names none.
  final ValueNotifier<Category?> chosen;

  /// The data the categories are picked from.
  final CategoryOperations<Category> data;

  /// What the dialog does, shown above the picker.
  final String? question;

  /// Whether the chosen category shows in its color below the picker.
  final bool showChosen;

  /// Category names offered as one-tap chips.
  final List<String> suggestions;

  @override
  State<PickCategoryChooser> createState() => _PickCategoryChooserState();
}

/// State of [PickCategoryChooser]: shows a tapped suggestion in the picker, and disposes the choice once the dialog
/// has gone.
class _PickCategoryChooserState extends State<PickCategoryChooser> {
  /// The category the picker shows; changes only on a tapped suggestion, so typing is never overwritten.
  late Category? _shown = widget.chosen.value;

  @override
  void dispose() {
    widget.chosen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ValueNotifier<Category?> chosen = widget.chosen;
    final String? question = widget.question;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (question != null) ...<Widget>[Text(question), gapHuge()],
        pickerCategoryOf(
          key: const Key('key_pick_category'),
          data: widget.data,
          selected: _shown,
          onSelected: (Category? category) => chosen.value = category,
        ),
        if (widget.suggestions.isNotEmpty) ...<Widget>[
          gapHuge(),
          categorySuggestions(
            categoryNames: widget.suggestions,
            onSelected: (String name) => setState(() => _shown = chosen.value = widget.data.getCategoryByName(name)),
          ),
        ],
        if (widget.showChosen) ...<Widget>[
          gapHuge(),
          ValueListenableBuilder<Category?>(
            valueListenable: chosen,
            builder: (BuildContext context, Category? category, Widget? _) => category == null
                ? Text('?', style: getTextTheme(context).bodyLarge)
                : buildCategoryColorAndNameWidget(category),
          ),
        ],
      ],
    );
  }
}
