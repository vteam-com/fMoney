import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/shared/presentation/widgets/zoom_widget.dart';
import 'package:money/views/home/ai/claude_desktop_setup_service.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:money/widgets/components/grouped_row_widget.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/pure/circle_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// Row width below which the Connect button shows only its icon, with its caption as tooltip.
const double _captionedButtonMinWidth = 480;

const List<_LocaleOption> _localeOptions = <_LocaleOption>[
  _LocaleOption(code: 'en', labelKey: AppTranslationKeys.languageEnglish),
  _LocaleOption(code: 'es', labelKey: AppTranslationKeys.languageSpanish),
  _LocaleOption(code: 'fr', labelKey: AppTranslationKeys.languageFrench),
  _LocaleOption(code: 'pt', labelKey: AppTranslationKeys.languagePortuguese),
];

/// Represents a supported locale option in settings.
class _LocaleOption {
  /// Creates a locale option with locale [code] and translation [labelKey].
  const _LocaleOption({
    required this.code,
    required this.labelKey,
  });

  /// Locale code persisted in preferences.
  final String code;

  /// Translation key used for the locale display name.
  final String labelKey;
}

/// Displays the settings route content: every user preference, grouped in sections.
class SettingsPage extends StatelessWidget {
  /// Creates a settings page; [claudeDesktopSetup] connects Claude Desktop (by default to the bridge shipped
  /// with this app).
  const SettingsPage({super.key, this.claudeDesktopSetup});

  /// Connects Claude Desktop to fMoney; null for the bridge shipped with this app.
  final ClaudeDesktopSetupService? claudeDesktopSetup;
  @override
  Widget build(BuildContext context) {
    final AppServices services = AppScope.of(context);
    final PreferenceController preferenceController = services.preferenceController;
    final ThemeController themeController = services.themeController;
    final Listenable controllers = Listenable.merge(<Listenable>[
      preferenceController,
      themeController,
    ]);

    return AnimatedBuilder(
      animation: controllers,
      builder: (BuildContext context, Widget? _) {
        return myDrillInScaffold(
          context,
          title: AppL10n.tr(AppTranslationKeys.settings),
          body: ListView(
            padding: const EdgeInsets.all(SizeForPadding.large),
            children: <Widget>[
              _buildAppearanceSection(context, themeController),
              gapHuge(),
              _buildGeneralSection(preferenceController),
              if (isPlatformDesktop()) ...<Widget>[
                gapHuge(),
                _buildClaudeDesktopSection(preferenceController, claudeDesktopSetup ?? ClaudeDesktopSetupService()),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Builds the Appearance section: dark mode, theme color and text zoom.
  Widget _buildAppearanceSection(BuildContext context, ThemeController themeController) {
    return SectionCard(
      title: AppL10n.tr(AppTranslationKeys.appearance),
      separated: true,
      children: <Widget>[
        GroupedRow.toggle(
          leading: Icon(themeController.isDarkTheme ? CupertinoIcons.moon : CupertinoIcons.sun_max),
          title: AppL10n.tr(AppTranslationKeys.darkMode),
          value: themeController.isDarkTheme,
          onChanged: (bool _) => themeController.toggleThemeMode(),
        ),
        GroupedRow(
          leading: const Icon(CupertinoIcons.paintbrush),
          title: AppL10n.tr(AppTranslationKeys.themeColor),
          subtitle: _buildThemeColorSelector(context, themeController),
        ),
        GroupedRow(
          leading: const Icon(CupertinoIcons.textformat),
          title: AppL10n.tr(AppTranslationKeys.zoom),
          trailing: ZoomIncreaseDecrease(
            onDecrease: themeController.fontScaleDecrease,
            onIncrease: themeController.fontScaleIncrease,
          ),
        ),
      ],
    );
  }

  /// Builds the Claude Desktop section: whether Claude Desktop may use fMoney's tools, what that shares, and,
  /// when this build ships the bridge, the row that adds fMoney to Claude Desktop with [setup].
  Widget _buildClaudeDesktopSection(PreferenceController preferenceController, ClaudeDesktopSetupService setup) {
    return SectionCard(
      title: AppL10n.tr(AppTranslationKeys.claudeDesktop),
      separated: true,
      children: <Widget>[
        GroupedRow.toggle(
          leading: const Icon(CupertinoIcons.sparkles),
          title: AppL10n.tr(AppTranslationKeys.allowClaudeDesktop),
          subtitle: Text(AppL10n.tr(AppTranslationKeys.allowClaudeDesktopDetails)),
          value: preferenceController.allowClaudeDesktop,
          onChanged: (bool value) => preferenceController.allowClaudeDesktop = value,
        ),
        if (setup.hasBridge) _buildConnectClaudeDesktopRow(preferenceController, setup),
      ],
    );
  }

  /// Builds the row that adds fMoney to Claude Desktop with [setup], or says it is connected; its Connect
  /// button shows only its icon where the row is narrow.
  Widget _buildConnectClaudeDesktopRow(PreferenceController preferenceController, ClaudeDesktopSetupService setup) {
    final bool connected = setup.isConnected;
    final String caption = AppL10n.tr(AppTranslationKeys.connectClaudeDesktop);
    void connect() => _connectClaudeDesktop(preferenceController, setup);
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        return GroupedRow(
          leading: const Icon(CupertinoIcons.link),
          title: AppL10n.tr(AppTranslationKeys.setUpClaudeDesktop),
          subtitle: Text(
            AppL10n.tr(
              connected ? AppTranslationKeys.claudeDesktopConnected : AppTranslationKeys.connectClaudeDesktopDetails,
            ),
          ),
          trailing: connected
              ? null
              : constraints.maxWidth < _captionedButtonMinWidth
              ? MyIconButton(icon: CupertinoIcons.link, tooltip: caption, onPressed: connect)
              : MyButton(text: caption, onPressed: connect),
        );
      },
    );
  }

  /// Builds the General section: language, closed-account visibility and the Rentals view.
  Widget _buildGeneralSection(PreferenceController preferenceController) {
    return SectionCard(
      title: AppL10n.tr(AppTranslationKeys.general),
      separated: true,
      children: <Widget>[
        GroupedRow(
          leading: const Icon(CupertinoIcons.globe),
          title: AppL10n.tr(AppTranslationKeys.language),
          trailing: MyDropdown<String>(
            value: _selectedLocaleCode(preferenceController.localeCode),
            items: <String, String>{
              for (final _LocaleOption option in _localeOptions) option.code: AppL10n.tr(option.labelKey),
            },
            onChanged: (String value) => preferenceController.localeCode = value,
          ),
        ),
        GroupedRow.toggle(
          leading: const Icon(CupertinoIcons.archivebox),
          title: AppL10n.tr(AppTranslationKeys.viewClosedAccounts),
          value: preferenceController.includeClosedAccounts,
          onChanged: (bool value) => preferenceController.includeClosedAccounts = value,
        ),
        GroupedRow.toggle(
          leading: Icon(ViewId.viewRentals.getIconData()),
          title: AppL10n.tr(AppTranslationKeys.navRentals),
          subtitle: Text(AppL10n.tr(AppTranslationKeys.navRentalsDetails)),
          value: preferenceController.includeRentalManagement,
          onChanged: (bool value) => preferenceController.includeRentalManagement = value,
        ),
      ],
    );
  }

  /// Builds a segmented control with one segment per theme color: a solid circle of the color beside its name,
  /// so the colors can be told apart without seeing them; the segments wrap onto more lines where the row is narrow.
  Widget _buildThemeColorSelector(BuildContext context, ThemeController themeController) {
    final List<String> names = themeController.themeColorNames;
    final List<Color> colors = themeController.themeColors;
    return mySegmentSelector(
      context: context,
      wraps: true,
      segments: <ButtonSegment<int>>[
        for (int index = 0; index < colors.length; index++)
          ButtonSegment<int>(
            value: index,
            icon: MyCircle(colorFill: colors[index], size: SizeForIcon.small),
            label: Text(names[index], key: Key('key_theme_${names[index]}')),
          ),
      ],
      selectedId: themeController.colorSelected,
      onSelectionChanged: (int index) {
        themeController.setThemeColor(index);
        DataFileController.to.update();
      },
    );
  }

  /// Adds fMoney to Claude Desktop with [setup] and turns on its access, which redraws the page as connected;
  /// says so when Claude Desktop's settings file cannot be updated.
  void _connectClaudeDesktop(PreferenceController preferenceController, ClaudeDesktopSetupService setup) {
    try {
      setup.connect();
    } on Exception {
      SnackBarService.displayError(message: AppL10n.tr(AppTranslationKeys.claudeDesktopSetupFailed));
      return;
    }
    preferenceController.allowClaudeDesktop = true;
  }

  /// Returns a locale code that exists in [_localeOptions].
  String _selectedLocaleCode(String localeCode) {
    for (final _LocaleOption option in _localeOptions) {
      if (option.code == localeCode) {
        return option.code;
      }
    }
    return _localeOptions.first.code;
  }
}
