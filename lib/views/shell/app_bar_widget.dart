import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/screen_width_helper.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/import_wizard_view.dart';
import 'package:money/views/shell/app_command_model.dart';
import 'package:money/views/shell/app_commands_helper.dart';
import 'package:money/views/shell/app_menu_bar_widget.dart';
import 'package:money/views/shell/app_title_widget.dart';
import 'package:money/widgets/components/popup_menu_icon_button.dart';
import 'package:money/widgets/components/three_part_label_widget.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

const double _opacityEnabled = 1.0;
const double _opacityDisabled = 0.5;
const double _appBarHeight = 64.0;

/// A stateless widget for my app bar.
class MyAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MyAppBar({super.key});

  /// Builds the application app bar.
  @override
  Widget build(BuildContext context) {
    final AppServices services = AppScope.of(context);
    final ThemeController themeController = services.themeController;
    final PreferenceController preferencesController = services.preferenceController;

    // On macOS the bar sits beside the window buttons, except in full screen where macOS hides them
    return ValueListenableBuilder<bool>(
      valueListenable: MyWindowManager.isFullScreen,
      builder: (BuildContext _, bool _, Widget? _) {
        final double inset = MyWindowManager.windowButtonsInset;
        // Where the native menu bar holds the File commands, the file menu button goes and the title starts the bar
        final bool hasFileMenu = !AppMenuBar.isNative;
        return AppBar(
          toolbarHeight: _toolbarHeight,
          automaticallyImplyLeading: hasFileMenu,
          leadingWidth: hasFileMenu ? kToolbarHeight + inset : null,
          leading: hasFileMenu
              ? Padding(
                  padding: EdgeInsetsDirectional.only(start: inset),
                  child: Center(child: GlassGroup(children: <Widget>[_buildPopupMenu()])),
                )
              : null,
          centerTitle: hasFileMenu ? null : false,
          titleSpacing: hasFileMenu ? null : _titleSpacing(inset),
          title: AppTitle(),
          flexibleSpace: MyWindowManager.toolbarDragArea(),
          actions: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.only(end: SizeForPadding.normal),
              child: GlassGroup(
                children: <Widget>[
                  _buildAddButton(context),
                  if (!context.isWidthSmall) _buildToggleClosedAccountsButton(context, preferencesController),
                  _buildToggleThemeButton(themeController),
                  _buildSettingsMenu(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// The size this widget would prefer if it were otherwise unconstrained: Apple's unified toolbar height on macOS.
  @override
  Size get preferredSize => Size.fromHeight(_toolbarHeight);

  /// Builds the always-visible Add button: one place to add transactions, by file, bank download, paste,
  /// transfer or trade. Narrow screens show it as a + icon. It is tinted, not filled: filled accent marks a selection
  /// (sidebar row, segment), and a filled button next to them would read as one.
  Widget _buildAddButton(BuildContext context) {
    void onPressed() => showImportTransactionsWizard(Data(), context);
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

  /// Builds the toolbar menu of [commands] (those offered on this platform) behind an [icon] button.
  Widget _buildCommandsMenu({
    required Key key,
    required IconData icon,
    required String tooltip,
    required List<AppCommand> commands,
  }) {
    return myPopupMenuIconButton<AppCommand>(
      key: key,
      icon: icon,
      tooltip: tooltip,
      list: <PopupMenuItem<AppCommand>>[
        for (final AppCommand command in commands)
          if (command.isAvailable) _buildMenuItem(command),
      ],
      onSelected: (AppCommand command) => command.run(),
    );
  }

  /// Builds the popup menu item of [command], with its icon and shortcut; its key goes on the label so tests can
  /// tap it.
  PopupMenuItem<AppCommand> _buildMenuItem(AppCommand command) {
    return PopupMenuItem<AppCommand>(
      value: command,
      child: ThreePartLabel(
        key: command.key,
        icon: Icon(command.icon),
        text1: command.label,
        text2: command.shortcutCaption,
        small: true,
      ),
    );
  }

  /// Builds the main file/actions popup menu for the app bar.
  Widget _buildPopupMenu() {
    return _buildCommandsMenu(
      key: const Key('key_menu_button'),
      icon: CupertinoIcons.line_horizontal_3,
      tooltip: AppL10n.tr(AppTranslationKeys.fileMenuTooltip),
      commands: const <AppCommand>[
        appCommandFileNew,
        appCommandFileOpen,
        appCommandAddTransactions,
        appCommandRebalance,
        appCommandFileLocation,
        appCommandFileSave,
        appCommandFileSaveAsSqlite,
        appCommandFileSaveAsCsvZip,
        appCommandFileClose,
      ],
    );
  }

  /// Builds the settings popup menu: the Settings page and app-level actions (install, updates, about).
  /// Preferences such as theme color and zoom live on the Settings page, not here.
  Widget _buildSettingsMenu() {
    return _buildCommandsMenu(
      key: Constants.keySettingsButton,
      icon: CupertinoIcons.gear,
      tooltip: AppL10n.tr(AppTranslationKeys.settings),
      commands: const <AppCommand>[
        appCommandSettings,
        appCommandInstallPlatforms,
        appCommandCheckForUpdates,
        appCommandAbout,
      ],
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

  /// Space before the title: a wide gap after the macOS window buttons, so the title does not crowd them, and the
  /// usual padding where there are none ([inset] is zero).
  static double _titleSpacing(double inset) => inset > 0 ? inset + SizeForPadding.huge : SizeForPadding.normal;

  /// The bar's height: on macOS it shares the title bar with the window buttons, so it takes the title bar's height.
  static double get _toolbarHeight =>
      MyWindowManager.hasUnifiedToolbar ? MyWindowManager.macOSToolbarHeight : _appBarHeight;
}
