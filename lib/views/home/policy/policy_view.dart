import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/my_markdown_widget.dart';

/// A stateless widget for policy screen.
class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SizeForPadding.large),
        child: SingleChildScrollView(child: MyMarkdown(getMDContext())),
      ),
    );
  }

  /// Returns the privacy policy content as a Markdown string.
  String getMDContext() {
    return AppL10n.tr(AppTranslationKeys.privacyPolicyMarkdown);
  }
}
