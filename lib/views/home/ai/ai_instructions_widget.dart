import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_svg_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';

const double _ollamaLogoSize = 64.0;

/// Widest the card gets in the middle of the view.
const double _cardMaxWidth = 500.0;

/// A stateless widget for view ai instructions.
class ViewAIInstructions extends StatelessWidget {
  const ViewAIInstructions({
    super.key,
    this.isOllamaInstalled = false,
    this.isOllamaRunning = false,
    this.onCheckStatus,
    this.onInstall,
  });

  final bool isOllamaInstalled;
  final bool isOllamaRunning;
  final VoidCallback? onCheckStatus;
  final VoidCallback? onInstall;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SectionCard(
        maxWidth: _cardMaxWidth,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          MySvg(
            assetName: 'ollama.svg',
            size: _ollamaLogoSize,
            color: Theme.of(context).colorScheme.primary,
          ),
          gapHuge(),
          TextTitle(AppL10n.tr(AppTranslationKeys.ollamaAiAssistant)),
          gapNormal(),
          Text(
            AppL10n.tr(AppTranslationKeys.ollamaIsRequiredToUseTheAiAssistantClickBelowToInstallIt),
            textAlign: TextAlign.center,
          ),
          gapHuge(),
          if (!isOllamaInstalled)
            MyButton(text: AppL10n.tr(AppTranslationKeys.installOllamaNow), onPressed: onInstall, isPrimary: true),
          if (!isOllamaRunning)
            MyButton(text: AppL10n.tr(AppTranslationKeys.runOllama), onPressed: onCheckStatus, isPrimary: true),
        ],
      ),
    );
  }
}
