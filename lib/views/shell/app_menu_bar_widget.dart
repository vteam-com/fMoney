import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/shell/app_command_model.dart';
import 'package:money/views/shell/app_commands_helper.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// The native macOS menu bar, following Apple's Human Interface Guidelines: the app menu (About, Settings ⌘,,
/// updates, Services, Hide, Quit), File, View and Window. Commands that act on the open file are disabled while
/// no file is open. On every other platform it shows [child] alone.
class AppMenuBar extends StatelessWidget {
  const AppMenuBar({super.key, required this.child});

  /// The app the menu bar drives.
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (!isNative) {
      return child;
    }
    return ValueListenableBuilder<List<String>>(
      valueListenable: AppRouter.routeNames,
      builder: (BuildContext _, List<String> routeNames, Widget? app) => PlatformMenuBar(
        menus: _buildMenus(isFileOpen: routeNames.contains(Constants.routeHomePage)),
        child: app!,
      ),
      child: child,
    );
  }

  /// Whether the platform shows this native menu bar, so in-app menus that repeat its File commands can go.
  static bool get isNative => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  /// Builds the app menu, then File, View and Window; [isFileOpen] enables the commands that need an open file.
  List<PlatformMenuItem> _buildMenus({required bool isFileOpen}) {
    /// The menu items of [commands], those that need an open file disabled while none is open.
    PlatformMenuItemGroup group(List<AppCommand> commands) => PlatformMenuItemGroup(
      members: <PlatformMenuItem>[
        for (final AppCommand command in commands)
          PlatformMenuItem(
            label: command.label,
            shortcut: command.menuBarShortcut,
            onSelected: isFileOpen || !command.needsOpenFile ? command.run : null,
          ),
      ],
    );

    return <PlatformMenuItem>[
      PlatformMenu(
        label: AppL10n.tr(AppTranslationKeys.appTitle),
        menus: <PlatformMenuItem>[
          group(<AppCommand>[appCommandAbout]),
          group(<AppCommand>[appCommandSettings, appCommandCheckForUpdates, appCommandInstallPlatforms]),
          const PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.servicesSubmenu),
            ],
          ),
          const PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.hide),
              PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.hideOtherApplications),
              PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.showAllApplications),
            ],
          ),
          const PlatformMenuItemGroup(
            members: <PlatformMenuItem>[PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.quit)],
          ),
        ],
      ),
      PlatformMenu(
        label: AppL10n.tr(AppTranslationKeys.menuFile),
        menus: <PlatformMenuItem>[
          group(<AppCommand>[appCommandFileNew, appCommandFileOpen]),
          group(<AppCommand>[appCommandAddTransactions, appCommandRebalance]),
          group(<AppCommand>[appCommandFileSave, appCommandFileSaveAsSqlite, appCommandFileSaveAsCsvZip]),
          group(<AppCommand>[appCommandFileLocation, appCommandFileClose]),
        ],
      ),
      PlatformMenu(
        label: AppL10n.tr(AppTranslationKeys.menuView),
        menus: <PlatformMenuItem>[
          group(<AppCommand>[appCommandZoomReset, appCommandZoomIn, appCommandZoomOut]),
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              PlatformMenuItem(
                label: AppL10n.tr(AppTranslationKeys.toggleBrightness),
                onSelected: ThemeController.to.toggleThemeMode,
              ),
              PlatformMenuItem(
                label: AppL10n.tr(
                  PreferenceController.to.includeClosedAccounts
                      ? AppTranslationKeys.hideClosedAccounts
                      : AppTranslationKeys.viewClosedAccounts,
                ),
                onSelected: () =>
                    PreferenceController.to.includeClosedAccounts = !PreferenceController.to.includeClosedAccounts,
              ),
            ],
          ),
          const PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.toggleFullScreen),
            ],
          ),
        ],
      ),
      PlatformMenu(
        label: AppL10n.tr(AppTranslationKeys.menuWindow),
        menus: const <PlatformMenuItem>[
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.minimizeWindow),
              PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.zoomWindow),
            ],
          ),
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.arrangeWindowsInFront),
            ],
          ),
        ],
      ),
    ];
  }
}
