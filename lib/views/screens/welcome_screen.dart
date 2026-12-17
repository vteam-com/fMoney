import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/helpers/mru_dropdown_widget.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';

const double _footerOpacity = 0.5;

/// Side of the app icon that opens the welcome page.
const double _heroIconSize = 96;

/// Corner radius of the app icon at [_heroIconSize]: the icon's own rounded square, not a surface of the app.
const double _heroIconRadius = 16;

/// The app icon shown at the top of the welcome page.
const String _appIconAssetPath = 'assets/main_icon.png';

/// Represents the welcome page of the fMoney application.
///
/// This page is the initial screen displayed when the user launches the app. It
/// includes an app bar with the title AppL10n.tr(AppTranslationKeys.welcomeToFmoney) and
/// the welcome content with actions for starting a new file, opening an existing
/// file, or loading demo data. The [WelcomePage] shows the app's startup actions.
class WelcomePage extends StatelessWidget {
  /// Constructs a [WelcomePage] widget with the provided [key].
  const WelcomePage({super.key});

  /// Builds the welcome page scaffold, with a spinner instead of the actions while a file loads.
  @override
  Widget build(BuildContext context) {
    return myScaffold(
      context,
      myNavigationBar(context, AppL10n.tr(AppTranslationKeys.welcomeToFmoney)),
      ValueListenableBuilder<bool>(
        valueListenable: DataFileController.to.isLoading,
        builder: (BuildContext context, bool isLoading, Widget? _) =>
            isLoading ? const WorkingIndicator() : _buildWelcomeContent(context),
      ),
    );
  }

  /// Builds the column of welcome actions shown below the app bar.
  Widget _buildWelcomeContent(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Spacer(),
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(_heroIconRadius)),
            child: Image.asset(
              _appIconAssetPath,
              width: _heroIconSize,
              height: _heroIconSize,
              excludeFromSemantics: true,
            ),
          ),
          gapHuge(),
          Text(AppL10n.tr(AppTranslationKeys.appName), style: Theme.of(context).textTheme.headlineMedium),
          gapMedium(),
          Text(
            AppL10n.tr(AppTranslationKeys.welcomeTagline),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          gapGiant(),
          Wrap(
            alignment: WrapAlignment.center,
            runAlignment: WrapAlignment.center,
            spacing: SizeForPadding.normal,
            runSpacing: SizeForPadding.normal,
            children: <Widget>[
              MyButton(
                onPressed: () async {
                  if (await DataFileController.to.onFileNew()) {
                    AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeHomePage);
                  }
                },
                text: AppL10n.tr(AppTranslationKeys.newFile),
                icon: CupertinoIcons.doc,
              ),
              MyButton(
                onPressed: () async {
                  final bool succeeded = await DataFileController.to.onFileOpen();
                  if (succeeded) {
                    AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeHomePage);
                  }
                },
                text: AppL10n.tr(AppTranslationKeys.openFile),
                icon: CupertinoIcons.folder,
              ),
              MyButton(
                onPressed: () async {
                  if (!await DataFileController.to.onFileClose()) {
                    return;
                  }
                  await DataFileController.to.loadDemoData();
                  AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeHomePage);
                },
                text: AppL10n.tr(AppTranslationKeys.useDemoData),
                icon: CupertinoIcons.play_circle,
                isPrimary: true,
              ),
            ],
          ),
          gapHuge(),
          const MruDropdown(),
          const Spacer(),
          Opacity(
            opacity: _footerOpacity,
            // wraps onto two lines when narrow, like the actions above
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: SizeForPadding.huge,
              children: <Widget>[
                MyButton(
                  text: AppL10n.tr(AppTranslationKeys.privacyPolicy),
                  onPressed: () {
                    AppRouter.pushNamed<dynamic>(Constants.routePolicyPage);
                  },
                  isPlain: true,
                ),
                MyButton(
                  text: AppL10n.tr(AppTranslationKeys.licenses),
                  onPressed: () {
                    showLicensePage(context: context);
                  },
                  isPlain: true,
                ),
              ],
            ),
          ),
          gapHuge(),
        ],
      ),
    );
  }
}
