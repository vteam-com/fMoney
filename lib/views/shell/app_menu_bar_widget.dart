import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:money/helpers/app_intents_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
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
    return <PlatformMenuItem>[
      PlatformMenu(
        label: AppL10n.tr(AppTranslationKeys.appTitle),
        menus: <PlatformMenuItem>[
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[_command(AppTranslationKeys.aboutMenuItem, Constants.commandAbout)],
          ),
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              _command(
                AppTranslationKeys.settingsMenuItem,
                Constants.commandSettings,
                shortcut: const SingleActivator(LogicalKeyboardKey.comma, meta: true),
              ),
              _command(AppTranslationKeys.checkForUpdatesMenuItem, Constants.commandCheckForUpdates),
              _command(AppTranslationKeys.installAppMenuItem, Constants.commandInstallPlatforms),
            ],
          ),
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
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              _command(
                AppTranslationKeys.newMenuItem,
                Constants.commandFileNew,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyN, meta: true),
              ),
              _command(
                AppTranslationKeys.openMenuItem,
                Constants.commandFileOpen,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyO, meta: true),
              ),
            ],
          ),
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              _command(
                AppTranslationKeys.addTransactionsMenuItem,
                Constants.commandAddTransactions,
                isEnabled: isFileOpen,
              ),
              _intent(
                AppTranslationKeys.rebalanceMenuItem,
                const RebalanceIntent(),
                LogicalKeyboardKey.keyR,
                isEnabled: isFileOpen,
              ),
            ],
          ),
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              _command(
                AppTranslationKeys.save,
                Constants.commandFileSave,
                isEnabled: isFileOpen,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyS, meta: true),
              ),
              _command(AppTranslationKeys.saveAsSqlite, Constants.commandFileSaveAsSqlite, isEnabled: isFileOpen),
              _command(AppTranslationKeys.saveAsCsvZip, Constants.commandFileSaveAsCsvZip, isEnabled: isFileOpen),
            ],
          ),
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              _command(AppTranslationKeys.fileLocationMenuItem, Constants.commandFileLocation, isEnabled: isFileOpen),
              _command(AppTranslationKeys.closeFile, Constants.commandFileClose, isEnabled: isFileOpen),
            ],
          ),
        ],
      ),
      PlatformMenu(
        label: AppL10n.tr(AppTranslationKeys.menuView),
        menus: <PlatformMenuItem>[
          PlatformMenuItemGroup(
            members: <PlatformMenuItem>[
              _intent(AppTranslationKeys.zoomActualSize, const ZoomResetIntent(), LogicalKeyboardKey.digit0),
              _intent(AppTranslationKeys.zoomIn, const ZoomInIntent(), LogicalKeyboardKey.equal),
              _intent(AppTranslationKeys.zoomOut, const ZoomOutIntent(), LogicalKeyboardKey.minus),
            ],
          ),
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

  /// A menu item labelled by [labelKey] that runs the app [command]; disabled (greyed) when [isEnabled] is false.
  PlatformMenuItem _command(String labelKey, int command, {bool isEnabled = true, MenuSerializableShortcut? shortcut}) {
    return PlatformMenuItem(
      label: AppL10n.tr(labelKey),
      shortcut: shortcut,
      onSelected: isEnabled ? () => runAppCommand(command) : null,
    );
  }

  /// A menu item labelled by [labelKey] that invokes [intent], the same action ⌘[key] triggers in the app.
  PlatformMenuItem _intent(String labelKey, Intent intent, LogicalKeyboardKey key, {bool isEnabled = true}) {
    return PlatformMenuItem(
      label: AppL10n.tr(labelKey),
      shortcut: SingleActivator(key, meta: true),
      onSelected: isEnabled ? () => _invokeIntent(intent) : null,
    );
  }

  /// Invokes [intent] through the app's root [Actions], as its keyboard shortcut does.
  void _invokeIntent(Intent intent) {
    final BuildContext? context = AppRouter.context;
    if (context != null) {
      Actions.maybeInvoke<Intent>(context, intent);
    }
  }
}
