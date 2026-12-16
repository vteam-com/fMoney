import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/github_artifacts_service.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/pure/box_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:url_launcher/url_launcher.dart';

const double _chatIconSize = 64.0;

/// Desktop app archive of each platform where the chat runs, by its `SharedStrings.platformKey*`,
/// with the translation key of the platform's name.
const Map<TargetPlatform, (String, String)> _chatDesktopApps = <TargetPlatform, (String, String)>{
  TargetPlatform.macOS: (SharedStrings.platformKeyMacos, AppTranslationKeys.platformMacos),
  TargetPlatform.windows: (SharedStrings.platformKeyWindows, AppTranslationKeys.platformWindows),
};

/// The Chat segment where the chat cannot run (in a browser, or on a phone): says it is in the desktop app,
/// and when the device is a Mac or a Windows PC, offers to download that app.
class AiChatDesktopOnly extends StatelessWidget {
  /// Creates the explanation, offering the desktop app of [defaultTargetPlatform], the browser's own in a browser.
  const AiChatDesktopOnly({super.key});

  @override
  Widget build(BuildContext context) {
    final (String, String)? app = _chatDesktopApps[defaultTargetPlatform];
    return Center(
      child: SingleChildScrollView(
        child: Box(
          padding: SizeForPadding.large,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(CupertinoIcons.sparkles, size: _chatIconSize, color: Theme.of(context).colorScheme.primary),
              gapHuge(),
              TextTitle(AppL10n.tr(AppTranslationKeys.assistantChatDesktopOnlyTitle)),
              gapNormal(),
              Text(AppL10n.tr(AppTranslationKeys.assistantChatDesktopOnlyMessage), textAlign: TextAlign.center),
              if (app != null) ...<Widget>[
                gapHuge(),
                MyButton(
                  text: AppL10n.tr(
                    AppTranslationKeys.assistantInstallOnPlatform,
                    params: <String, String>{'platform': AppL10n.tr(app.$2)},
                  ),
                  icon: CupertinoIcons.cloud_download,
                  isPrimary: true,
                  onPressed: () => launchUrl(
                    Uri.parse(GitHubArtifactsService.latestReleaseAssetUrl('mymoney-app-${app.$1}.zip')),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
