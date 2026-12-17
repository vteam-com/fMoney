import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/widgets/pure/count_badge_widget.dart';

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
      builder: (BuildContext _, Widget? _) =>
          CountBadge(count: BookkeepingAdvisor.instance.suggestions.length, child: child),
    );
  }
}
