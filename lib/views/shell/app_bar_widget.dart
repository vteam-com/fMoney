import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/import_wizard_view.dart';
import 'package:money/views/shell/app_title_widget.dart';
import 'package:money/widgets/components/app_update_banner_widget.dart';
import 'package:money/widgets/components/popup_menu_icon_button.dart';
import 'package:money/widgets/components/three_part_label_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

const double _opacityEnabled = 1.0;
const double _opacityDisabled = 0.5;
const double _appBarHeight = 64.0;

/// A stateless widget for my app bar.
class MyAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MyAppBar({super.key});

  /// The size this widget would prefer if it were otherwise unconstrained.
  @override
  final Size preferredSize = const Size.fromHeight(_appBarHeight);

  /// Builds the application app bar.
  @override
  Widget build(BuildContext context) {
    final AppServices services = AppScope.of(context);
    final ThemeController themeController = services.themeController;
    final PreferenceController preferencesController = services.preferenceController;

    return AppBar(
      toolbarHeight: _appBarHeight,
      leading: _buildPopupMenu(),
      title: AppTitle(),
      actions: <Widget>[
        _buildAddButton(context),
        if (!context.isWidthSmall) _buildToggleClosedAccountsButton(context, preferencesController),
        _buildToggleThemeButton(themeController),
        _buildSettingsMenu(context),
      ],
    );
  }

  /// Handles the settings menu actions: settings, install, updates and about.
  void onAppBarAction(BuildContext context, int value) {
    switch (value) {
      case Constants.commandSettings:
        Navigator.of(context).pushNamed(Constants.routeSettingsPage);
        break;
      case Constants.commandInstallPlatforms:
        Navigator.of(context).pushNamed(Constants.routeInstallPlatformsPage);
        break;
      case Constants.commandCheckForUpdates:
        checkForAppUpdate(fromMenu: true);
        break;
      case Constants.commandAbout:
        Navigator.of(context).pushNamed(Constants.routeAboutPage);
        break;
      default:
        AppLogger.warning(
          module: 'app_bar_widget',
          operation: 'onAppBarAction',
          message: 'Unhandled settings menu item: $value',
        );
    }
  }

  /// Builds the always-visible Add button: one place to add transactions, by file, bank download, paste,
  /// transfer or trade. Narrow screens show it as a + icon. It is tinted, not filled: filled accent marks a selection
  /// (sidebar row, segment), and a filled button next to them would read as one.
  Widget _buildAddButton(BuildContext context) {
    void onPressed() => showImportTransactionsWizard(context);
    if (context.isWidthSmall) {
      return MyIconButton(
        key: Constants.keyAppBarAddButton,
        icon: CupertinoIcons.add,
        tooltip: AppL10n.tr(AppTranslationKeys.addNewTransactions),
        onPressed: onPressed,
      );
    }
    return MyButton(
      key: Constants.keyAppBarAddButton,
      text: AppL10n.tr(AppTranslationKeys.add),
      icon: CupertinoIcons.add,
      onPressed: onPressed,
    );
  }

  /// Builds a popup menu item for the app bar menus; [key] goes on the label so tests can tap it.
  PopupMenuItem<int> _buildMenuItem(
    int value,
    String caption,
    IconData iconData, {
    Key? key,
    String? shortcut,
  }) {
    return PopupMenuItem<int>(
      value: value,
      child: ThreePartLabel(
        key: key,
        icon: Icon(iconData),
        text1: caption,
        text2: shortcut ?? '',
        small: true,
      ),
    );
  }

  /// Builds the main file/actions popup menu for the app bar.
  Widget _buildPopupMenu() {
    final List<PopupMenuItem<int>> menuItems = <PopupMenuItem<int>>[
      _buildMenuItem(
        Constants.commandFileNew,
        AppL10n.tr(AppTranslationKeys.newMenuItem),
        CupertinoIcons.doc_text_viewfinder,
        shortcut: AppL10n.tr(AppTranslationKeys.shortcutNewFile),
      ),
      _buildMenuItem(
        Constants.commandFileOpen,
        AppL10n.tr(AppTranslationKeys.openMenuItem),
        CupertinoIcons.doc,
        shortcut: AppL10n.tr(AppTranslationKeys.shortcutOpenFile),
      ),
      _buildMenuItem(
        Constants.commandAddTransactions,
        AppL10n.tr(AppTranslationKeys.addTransactionsMenuItem),
        CupertinoIcons.doc_on_clipboard,
        shortcut: AppL10n.tr(AppTranslationKeys.shortcutAddTransactions),
      ),
      _buildMenuItem(
        Constants.commandRebalance,
        AppL10n.tr(AppTranslationKeys.rebalanceMenuItem),
        CupertinoIcons.arrow_clockwise,
        shortcut: AppL10n.tr(AppTranslationKeys.shortcutRebalance),
      ),
      if (!kIsWeb && !isPlatformMobile())
        _buildMenuItem(
          Constants.commandFileLocation,
          AppL10n.tr(AppTranslationKeys.fileLocationMenuItem),
          CupertinoIcons.folder_open,
        ),
      if (!kIsWeb) ...<PopupMenuItem<int>>[
        _buildMenuItem(Constants.commandFileSave, AppL10n.tr(AppTranslationKeys.save), CupertinoIcons.floppy_disk),
        _buildMenuItem(
          Constants.commandFileSaveAsSqlite,
          AppL10n.tr(AppTranslationKeys.saveAsSqlite),
          CupertinoIcons.floppy_disk,
        ),
        _buildMenuItem(
          Constants.commandFileSaveAsCsvZip,
          AppL10n.tr(AppTranslationKeys.saveAsCsvZip),
          CupertinoIcons.floppy_disk,
        ),
      ],
      _buildMenuItem(Constants.commandFileClose, AppL10n.tr(AppTranslationKeys.closeFile), CupertinoIcons.xmark),
    ];

    return myPopupMenuIconButton(
      key: const Key('key_menu_button'),
      icon: CupertinoIcons.line_horizontal_3,
      tooltip: AppL10n.tr(AppTranslationKeys.fileMenuTooltip),
      list: menuItems,
      onSelected: _handleMenuSelection,
    );
  }

  /// Builds the settings popup menu: the Settings page and app-level actions (install, updates, about).
  /// Preferences such as theme color and zoom live on the Settings page, not here.
  Widget _buildSettingsMenu(BuildContext context) {
    final List<PopupMenuItem<int>> actionList = <PopupMenuItem<int>>[
      _buildMenuItem(
        Constants.commandSettings,
        AppL10n.tr(AppTranslationKeys.settingsMenuItem),
        CupertinoIcons.gear,
        key: const Key('key_settings'),
      ),
      _buildMenuItem(
        Constants.commandInstallPlatforms,
        AppL10n.tr(AppTranslationKeys.installAppMenuItem),
        CupertinoIcons.desktopcomputer,
        key: Constants.keyPlatformsButton,
      ),
      if (!kIsWeb && !isPlatformMobile())
        _buildMenuItem(
          Constants.commandCheckForUpdates,
          AppL10n.tr(AppTranslationKeys.checkForUpdatesMenuItem),
          CupertinoIcons.arrow_down_circle,
          key: const Key('key_check_for_updates'),
        ),
      _buildMenuItem(
        Constants.commandAbout,
        AppL10n.tr(AppTranslationKeys.aboutMenuItem),
        CupertinoIcons.info,
        key: const Key('key_about'),
      ),
    ];

    return myPopupMenuIconButton(
      key: Constants.keySettingsButton,
      icon: CupertinoIcons.gear,
      tooltip: AppL10n.tr(AppTranslationKeys.settings),
      list: actionList,
      onSelected: (int value) => onAppBarAction(context, value),
    );
  }

  /// Builds an icon button that toggles inclusion of closed accounts.
  Widget _buildToggleClosedAccountsButton(
    BuildContext context,
    PreferenceController preferencesController,
  ) {
    final double opacity = preferencesController.includeClosedAccounts ? _opacityEnabled : _opacityDisabled;
    return MyIconButton(
      icon: CupertinoIcons.archivebox_fill,
      size: SizeForIcon.medium,
      color: getColorTheme(context).onSurfaceVariant.withValues(alpha: opacity),
      onPressed: () => preferencesController.includeClosedAccounts = !preferencesController.includeClosedAccounts,
      tooltip: preferencesController.includeClosedAccounts
          ? AppL10n.tr(AppTranslationKeys.hideClosedAccounts)
          : AppL10n.tr(AppTranslationKeys.viewClosedAccounts),
    );
  }

  /// Builds an icon button that toggles light/dark theme mode.
  Widget _buildToggleThemeButton(ThemeController themeController) {
    return MyIconButton(
      key: const Key('key_toggle_mode'),
      icon: themeController.isDarkTheme ? CupertinoIcons.sun_max : CupertinoIcons.moon_fill,
      onPressed: ThemeController.to.toggleThemeMode,
      tooltip: AppL10n.tr(AppTranslationKeys.toggleBrightness),
    );
  }

  /// Handles selections from the main file/actions popup menu.
  void _handleMenuSelection(int index) {
    switch (index) {
      case Constants.commandFileNew:
        DataFileController.to.onFileNew().then((bool created) {
          if (created) {
            AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeHomePage);
          }
        });
        break;
      case Constants.commandFileOpen:
        DataFileController.to.onFileOpen().then((bool opened) {
          if (opened) {
            AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeHomePage);
          }
        });
        break;
      case Constants.commandFileLocation:
        DataFileController.to.onShowFileLocation();
        break;
      case Constants.commandAddTransactions:
        showImportTransactionsWizard();
        break;
      case Constants.commandRebalance:
        Data().recalculateBalances();
        break;
      case Constants.commandFileSave:
        DataFileController.to.onSave();
        break;
      case Constants.commandFileSaveAsSqlite:
        DataFileController.to.onSaveAs(SharedStrings.fileExtensionMmdb);
        break;
      case Constants.commandFileSaveAsCsvZip:
        DataFileController.to.onSaveAs(SharedStrings.fileExtensionMmcsv);
        break;
      case Constants.commandFileClose:
        DataFileController.to.onFileClose().then((bool closed) {
          if (closed) {
            AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeWelcomePage);
          }
        });
        break;
      default:
        AppLogger.warning(
          module: 'app_bar_widget',
          operation: '_handleMenuSelection',
          message: 'Unhandled menu item: $index',
        );
    }
  }
}
