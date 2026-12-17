import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/github_artifacts_service.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:money/widgets/components/grouped_row_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';
import 'package:url_launcher/url_launcher.dart';

const double _platformsPageWidth = 400.0;

/// The page listing where the app runs, as Apple's grouped lists: the desktop apps, the mobile apps and the web app,
/// each row opening its download or its site.
class PlatformsPage extends StatefulWidget {
  const PlatformsPage({super.key});

  @override
  State<PlatformsPage> createState() => _PlatformsPageState();
}

class _PlatformsPageState extends State<PlatformsPage> {
  late Future<Map<String, String>> _artifactUrlsFuture;

  @override
  void initState() {
    super.initState();
    _artifactUrlsFuture = GitHubArtifactsService.getLatestArtifactUrls();
  }

  @override
  Widget build(BuildContext context) => myDrillInScaffold(
    context,
    title: AppL10n.tr(AppTranslationKeys.availableOn),
    maxWidth: _platformsPageWidth,
    body: Center(
      child: SingleChildScrollView(
        child: FutureBuilder<Map<String, String>>(
          future: _artifactUrlsFuture,
          builder: (BuildContext _, AsyncSnapshot<Map<String, String>> snapshot) {
            final Map<String, String> artifactUrls = snapshot.data ?? GitHubArtifactsService.fallbackUrls;

            return Column(
              spacing: SizeForPadding.huge,
              children: <Widget>[
                SectionCard(
                  separated: true,
                  children: <Widget>[
                    _buildPlatformItem(
                      AppL10n.tr(AppTranslationKeys.platformMacos),
                      'assets/images/platforms/platformDesktopMacOS.png',
                      AppL10n.tr(AppTranslationKeys.platformDesktopIntelSiliconSoftware),
                      artifactUrls[SharedStrings.platformKeyMacos]!,
                    ),
                    _buildPlatformItem(
                      AppL10n.tr(AppTranslationKeys.platformWindows),
                      'assets/images/platforms/platformDesktopWindows.png',
                      AppL10n.tr(AppTranslationKeys.platformDesktop64bitSoftware),
                      artifactUrls[SharedStrings.platformKeyWindows]!,
                    ),
                    _buildPlatformItem(
                      AppL10n.tr(AppTranslationKeys.platformLinux),
                      'assets/images/platforms/platformDesktopLinux.png',
                      AppL10n.tr(AppTranslationKeys.platformDesktopSoftware),
                      artifactUrls[SharedStrings.platformKeyLinux]!,
                    ),
                  ],
                ),
                SectionCard(
                  separated: true,
                  children: <Widget>[
                    _buildPlatformItem(
                      AppL10n.tr(AppTranslationKeys.platformIos),
                      'assets/images/platforms/platformMobileIOS.png',
                      AppL10n.tr(AppTranslationKeys.platformMobileComingSoon),
                      GitHubArtifactsService.repoUrl,
                    ),
                    _buildPlatformItem(
                      AppL10n.tr(AppTranslationKeys.platformAndroid),
                      'assets/images/platforms/platformMobileAndroid.png',
                      AppL10n.tr(AppTranslationKeys.platformMobileComingSoon),
                      GitHubArtifactsService.repoUrl,
                    ),
                  ],
                ),
                SectionCard(
                  separated: true,
                  children: <Widget>[
                    _buildPlatformItem(
                      AppL10n.tr(AppTranslationKeys.platformWebBrowser),
                      'assets/images/platforms/platformWeb.png',
                      AppL10n.tr(AppTranslationKeys.platformRunOnAnyOsWithMostBrowsers),
                      'https://money.vteam.com',
                    ),
                  ],
                ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.all(SizeForPadding.large),
                    child: WorkingIndicator(),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );

  /// Builds the grouped-list row of a platform: its logo [image], [name] and [description]; tapping it opens [url].
  Widget _buildPlatformItem(
    String name,
    String image,
    String description,
    String url,
  ) => GroupedRow(
    key: ValueKey<String>(name),
    leading: CircleAvatar(
      // ignore: a11y_theme_color - the platform logos are drawn for a white background
      backgroundColor: Colors.white,
      foregroundImage: AssetImage(image),
    ),
    title: name,
    subtitle: Text(description),
    chevron: true,
    onTap: () {
      launchUrl(Uri.parse(url));
    },
  );
}
