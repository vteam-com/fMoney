import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/shared/presentation/widgets/zoom_widget.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/pure/color_palette_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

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
  /// Creates a settings page.
  const SettingsPage({super.key});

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
              _buildAppearanceSection(themeController),
              const SizedBox(height: SizeForPadding.large),
              _buildGeneralSection(preferenceController),
              if (kDebugMode) ...<Widget>[
                const SizedBox(height: SizeForPadding.large),
                const SectionCard(children: <Widget>[ColorPalette()]),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Builds the Appearance section: dark mode, theme color and text zoom.
  Widget _buildAppearanceSection(ThemeController themeController) {
    return SectionCard(
      children: <Widget>[
        TextTitle.section(AppL10n.tr(AppTranslationKeys.appearance)),
        _buildSwitchRow(
          icon: themeController.isDarkTheme ? CupertinoIcons.moon : CupertinoIcons.sun_max,
          title: AppL10n.tr(AppTranslationKeys.darkMode),
          value: themeController.isDarkTheme,
          onChanged: (bool _) => themeController.toggleThemeMode(),
        ),
        _buildRow(
          icon: CupertinoIcons.paintbrush,
          title: AppL10n.tr(AppTranslationKeys.themeColor),
          subtitle: _buildThemeColorSwatches(themeController),
        ),
        _buildRow(
          icon: CupertinoIcons.textformat,
          title: AppL10n.tr(AppTranslationKeys.zoom),
          trailing: ZoomIncreaseDecrease(
            onDecrease: themeController.fontScaleDecrease,
            onIncrease: themeController.fontScaleIncrease,
          ),
        ),
      ],
    );
  }

  /// Builds the General section: language and closed-account visibility.
  Widget _buildGeneralSection(PreferenceController preferenceController) {
    return SectionCard(
      children: <Widget>[
        TextTitle.section(AppL10n.tr(AppTranslationKeys.general)),
        _buildRow(
          icon: CupertinoIcons.globe,
          title: AppL10n.tr(AppTranslationKeys.language),
          trailing: MyDropdown<String>(
            value: _selectedLocaleCode(preferenceController.localeCode),
            items: <String, String>{
              for (final _LocaleOption option in _localeOptions) option.code: AppL10n.tr(option.labelKey),
            },
            onChanged: (String value) => preferenceController.localeCode = value,
          ),
        ),
        _buildSwitchRow(
          icon: CupertinoIcons.archivebox,
          title: AppL10n.tr(AppTranslationKeys.viewClosedAccounts),
          value: preferenceController.includeClosedAccounts,
          onChanged: (bool value) => preferenceController.includeClosedAccounts = value,
        ),
      ],
    );
  }

  /// Builds one setting row: [icon], [title], an optional [subtitle] below and an optional [trailing] control.
  Widget _buildRow({
    required IconData icon,
    required String title,
    Widget? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap,
    );
  }

  /// Builds a setting row whose control is a switch; tapping anywhere on the row flips it.
  Widget _buildSwitchRow({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return _buildRow(
      icon: icon,
      title: title,
      trailing: Switch.adaptive(value: value, onChanged: onChanged),
      onTap: () => onChanged(!value),
    );
  }

  /// Builds one swatch per theme color; the selected one is filled and announced as selected.
  Widget _buildThemeColorSwatches(ThemeController themeController) {
    final List<String> names = themeController.themeColorNames;
    final List<Color> colors = themeController.themeColors;
    return Wrap(
      children: <Widget>[
        for (int index = 0; index < colors.length; index++)
          Semantics(
            selected: index == themeController.colorSelected,
            child: MyIconButton(
              key: Key('key_theme_${names[index]}'),
              icon: index == themeController.colorSelected ? CupertinoIcons.paintbrush_fill : CupertinoIcons.paintbrush,
              color: colors[index],
              tooltip: names[index],
              onPressed: () {
                themeController.setThemeColor(index);
                DataFileController.to.update();
              },
            ),
          ),
      ],
    );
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
