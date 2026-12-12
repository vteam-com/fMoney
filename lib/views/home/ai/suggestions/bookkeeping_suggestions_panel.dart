import 'package:money/data/models/data_access_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/suggestion_group_model.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestion_card.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

/// Lists the bookkeeping suggestions of one [group] for the open data; works without any AI model.
class BookkeepingSuggestionsPanel extends StatelessWidget {
  /// Creates the panel listing the suggestions of [group].
  const BookkeepingSuggestionsPanel({super.key, required this.group});

  /// Group of suggestions listed.
  final SuggestionGroup group;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[DataAccess.trackMutations, BookkeepingAdvisor.instance]),
      builder: (BuildContext context, Widget? _) {
        final List<BookkeepingSuggestion> suggestions = BookkeepingAdvisor.instance.suggestions
            .where((BookkeepingSuggestion s) => s.kind.group == group)
            .toList();
        if (suggestions.isEmpty) {
          return CenterMessage(message: AppL10n.tr(AppTranslationKeys.assistantNoSuggestions));
        }
        return ListView(
          padding: const EdgeInsets.all(SizeForPadding.normal),
          children: <Widget>[
            Text(AppL10n.tr(AppTranslationKeys.assistantSuggestionsIntro), style: getTextTheme(context).bodyMedium),
            gapNormal(),
            for (final BookkeepingSuggestion suggestion in suggestions)
              BookkeepingSuggestionCard(key: ValueKey<String>(_cardKey(suggestion)), suggestion: suggestion),
          ],
        );
      },
    );
  }
}

/// Returns the widget key of the card of [suggestion]. A transfer card keeps the same key as its pairs get linked one
/// by one, so it stays open; the others use the suggestion's own key.
String _cardKey(BookkeepingSuggestion suggestion) => suggestion.kind == SuggestionKind.unlinkedTransfer
    ? '${suggestion.kind.name}|${suggestion.subject}'
    : suggestion.key;
