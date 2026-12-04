import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';

/// Shows on [child] the number of bookkeeping suggestions waiting, like a compiler's warning count.
class SuggestionsBadge extends StatelessWidget {
  /// Creates a badge over [child].
  const SuggestionsBadge({super.key, required this.child});

  /// What the badge sits on, usually the Assistant navigation icon.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[DataAccess.trackMutations, BookkeepingAdvisor.instance]),
      builder: (BuildContext _, Widget? _) {
        final int count = BookkeepingAdvisor.instance.suggestions.length;
        return Badge(isLabelVisible: count > 0, label: Text(getIntAsText(count)), child: child);
      },
    );
  }
}
