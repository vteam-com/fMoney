import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/views/home/policy/policy_view.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';

/// Represents policy page.
class PolicyPage extends StatelessWidget {
  const PolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return myDrillInScaffold(
      context,
      title: AppL10n.tr(AppTranslationKeys.policy),
      body: const SafeArea(child: PolicyScreen()),
    );
  }
}
