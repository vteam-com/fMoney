import 'package:money/data/models/data_access_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestion_card.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

/// Lists the bookkeeping suggestions for the open data; works without any AI model.
class BookkeepingSuggestionsPanel extends StatelessWidget {
  /// Creates the panel.
  const BookkeepingSuggestionsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[DataAccess.trackMutations, BookkeepingAdvisor.instance]),
      builder: (BuildContext context, Widget? _) {
        final List<BookkeepingSuggestion> suggestions = BookkeepingAdvisor.instance.suggestions;
        if (suggestions.isEmpty) {
          return CenterMessage(message: AppL10n.tr(AppTranslationKeys.assistantNoSuggestions));
        }
        return ListView(
          padding: const EdgeInsets.all(SizeForPadding.normal),
          children: <Widget>[
            Text(AppL10n.tr(AppTranslationKeys.assistantSuggestionsIntro), style: getTextTheme(context).bodyMedium),
            gapMedium(),
            for (final BookkeepingSuggestion suggestion in suggestions)
              BookkeepingSuggestionCard(key: ValueKey<String>(suggestion.key), suggestion: suggestion),
          ],
        );
      },
    );
  }
}
