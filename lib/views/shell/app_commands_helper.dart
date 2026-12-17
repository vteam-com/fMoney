import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/file_save_captions_helper.dart';
import 'package:money/helpers/keyboard_shortcut_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/money_file_formats_helper.dart';
import 'package:money/views/imports/import_wizard_view.dart';
import 'package:money/views/imports/shared/transactions_text_import_view.dart';
import 'package:money/views/shell/app_command_model.dart';
import 'package:money/widgets/components/app_update_banner_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/theme_controller.dart';

// The app's commands: the toolbar's file and settings menus, the macOS menu bar and the keyboard shortcuts all
// offer these, each menu in its own order.

/// Opens the About page.
const AppCommand appCommandAbout = AppCommand(
  labelKey: AppTranslationKeys.aboutMenuItem,
  icon: CupertinoIcons.info,
  key: Key('key_about'),
  run: _openAbout,
);

/// Opens the Settings page; ⌘, in the macOS menu bar.
const AppCommand appCommandSettings = AppCommand(
  labelKey: AppTranslationKeys.settingsMenuItem,
  icon: CupertinoIcons.gear,
  shortcutKey: LogicalKeyboardKey.comma,
  isMenuBarShortcutOnly: true,
  key: Key('key_settings'),
  run: _openSettings,
);

/// Opens the page listing the app's builds for each platform.
const AppCommand appCommandInstallPlatforms = AppCommand(
  labelKey: AppTranslationKeys.installAppMenuItem,
  icon: CupertinoIcons.desktopcomputer,
  key: Constants.keyPlatformsButton,
  run: _openInstallPlatforms,
);

/// Checks for a newer release of the app and says what it found.
const AppCommand appCommandCheckForUpdates = AppCommand(
  labelKey: AppTranslationKeys.checkForUpdatesMenuItem,
  icon: CupertinoIcons.arrow_down_circle,
  isDesktopOnly: true,
  key: Key('key_check_for_updates'),
  run: _checkForUpdates,
);

/// Starts a new untitled file.
const AppCommand appCommandFileNew = AppCommand(
  labelKey: AppTranslationKeys.newMenuItem,
  icon: CupertinoIcons.doc,
  shortcutKey: LogicalKeyboardKey.keyN,
  run: _fileNew,
);

/// Opens a file the user picks.
const AppCommand appCommandFileOpen = AppCommand(
  labelKey: AppTranslationKeys.openMenuItem,
  icon: CupertinoIcons.folder,
  shortcutKey: LogicalKeyboardKey.keyO,
  run: _fileOpen,
);

/// Opens the wizard that adds transactions: by file, bank download, paste, transfer or trade.
const AppCommand appCommandAddTransactions = AppCommand(
  labelKey: AppTranslationKeys.addTransactionsMenuItem,
  icon: CupertinoIcons.doc_on_clipboard,
  needsOpenFile: true,
  run: _addTransactions,
);

/// Adds transactions typed or pasted as text; offered by its keyboard shortcut only.
const AppCommand appCommandAddTransactionsFromText = AppCommand(
  labelKey: AppTranslationKeys.manualBulkTextInput,
  shortcutKey: LogicalKeyboardKey.keyT,
  run: _addTransactionsFromText,
);

/// Recomputes the account balances, then says so.
const AppCommand appCommandRebalance = AppCommand(
  labelKey: AppTranslationKeys.rebalanceMenuItem,
  icon: CupertinoIcons.arrow_clockwise,
  shortcutKey: LogicalKeyboardKey.keyR,
  needsOpenFile: true,
  run: _rebalance,
);

/// Saves the open file, or downloads it where it cannot be written back; ⌘S in the macOS menu bar.
const AppCommand appCommandFileSave = AppCommand(
  labelKey: AppTranslationKeys.save,
  captionBuilder: _saveCaption,
  icon: CupertinoIcons.floppy_disk,
  shortcutKey: LogicalKeyboardKey.keyS,
  isMenuBarShortcutOnly: true,
  needsOpenFile: true,
  run: _fileSave,
);

/// Saves a copy of the open file as an SQLite database.
const AppCommand appCommandFileSaveAsSqlite = AppCommand(
  labelKey: AppTranslationKeys.saveAsSqlite,
  captionBuilder: saveAsSqliteCaption,
  icon: CupertinoIcons.floppy_disk,
  needsOpenFile: true,
  run: _fileSaveAsSqlite,
);

/// Saves a copy of the open file as a CSV-ZIP archive.
const AppCommand appCommandFileSaveAsCsvZip = AppCommand(
  labelKey: AppTranslationKeys.saveAsCsvZip,
  captionBuilder: saveAsCsvZipCaption,
  icon: CupertinoIcons.floppy_disk,
  needsOpenFile: true,
  run: _fileSaveAsCsvZip,
);

/// Shows the folder of the open file.
const AppCommand appCommandFileLocation = AppCommand(
  labelKey: AppTranslationKeys.fileLocationMenuItem,
  icon: CupertinoIcons.folder_open,
  needsOpenFile: true,
  isDesktopOnly: true,
  run: _fileLocation,
);

/// Closes the open file, after asking about unsaved changes.
const AppCommand appCommandFileClose = AppCommand(
  labelKey: AppTranslationKeys.closeFile,
  icon: CupertinoIcons.xmark,
  needsOpenFile: true,
  run: _fileClose,
);

/// Shows the app's text at its normal size.
const AppCommand appCommandZoomReset = AppCommand(
  labelKey: AppTranslationKeys.zoomActualSize,
  shortcutKey: LogicalKeyboardKey.digit0,
  run: _zoomReset,
);

/// Makes the app's text larger.
const AppCommand appCommandZoomIn = AppCommand(
  labelKey: AppTranslationKeys.zoomIn,
  shortcutKey: LogicalKeyboardKey.equal,
  run: _zoomIn,
);

/// Makes the app's text smaller.
const AppCommand appCommandZoomOut = AppCommand(
  labelKey: AppTranslationKeys.zoomOut,
  shortcutKey: LogicalKeyboardKey.minus,
  run: _zoomOut,
);

/// Every app command.
const List<AppCommand> appCommands = <AppCommand>[
  appCommandAbout,
  appCommandSettings,
  appCommandInstallPlatforms,
  appCommandCheckForUpdates,
  appCommandFileNew,
  appCommandFileOpen,
  appCommandAddTransactions,
  appCommandAddTransactionsFromText,
  appCommandRebalance,
  appCommandFileSave,
  appCommandFileSaveAsSqlite,
  appCommandFileSaveAsCsvZip,
  appCommandFileLocation,
  appCommandFileClose,
  appCommandZoomReset,
  appCommandZoomIn,
  appCommandZoomOut,
];

/// The keyboard bindings, with Ctrl or Cmd, of the commands the app binds a shortcut for.
Map<ShortcutActivator, VoidCallback> appCommandShortcuts() => <ShortcutActivator, VoidCallback>{
  for (final AppCommand command in appCommands)
    if (command.hasAppShortcut)
      for (final SingleActivator activator in ctrlOrCmdActivators(command.shortcutKey!)) activator: command.run,
};

/// Opens the About page.
void _openAbout() => AppRouter.pushNamed<dynamic>(Constants.routeAboutPage);

/// Opens the Settings page.
void _openSettings() => AppRouter.pushNamed<dynamic>(Constants.routeSettingsPage);

/// Opens the page of the app's builds for each platform.
void _openInstallPlatforms() => AppRouter.pushNamed<dynamic>(Constants.routeInstallPlatformsPage);

/// Checks for a newer release, saying what it found.
void _checkForUpdates() => checkForAppUpdate(fromMenu: true);

/// Starts a new file, then shows the home page.
void _fileNew() {
  DataFileController.to.onFileNew().then((bool created) {
    if (created) {
      AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeHomePage);
    }
  });
}

/// Opens a file the user picks, then shows the home page.
void _fileOpen() {
  DataFileController.to.onFileOpen().then((bool opened) {
    if (opened) {
      AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeHomePage);
    }
  });
}

/// Opens the add transactions wizard.
void _addTransactions() => showImportTransactionsWizard(Data());

/// Opens the text input of transactions.
void _addTransactionsFromText() => showImportTransactionsFromTextInput(AppRouter.context!, Data());

/// Recomputes the account balances and says it is done.
void _rebalance() {
  Data().recalculateBalances();
  SnackBarService.displayInfo(
    message: AppL10n.tr(AppTranslationKeys.success),
    title: AppL10n.tr(AppTranslationKeys.rebalanceMenuItem),
  );
}

/// The caption of Save: "Download" where saving downloads a copy.
String _saveCaption() => saveCaption(downloads: DataFileController.to.savesByDownload);

/// Saves the open file.
void _fileSave() => DataFileController.to.onSave();

/// Saves a copy of the open file as an SQLite database.
void _fileSaveAsSqlite() => DataFileController.to.onSaveAs(sqliteFileFormat);

/// Saves a copy of the open file as a CSV-ZIP archive.
void _fileSaveAsCsvZip() => DataFileController.to.onSaveAs(csvZipFileFormat);

/// Shows the folder of the open file.
void _fileLocation() => DataFileController.to.onShowFileLocation();

/// Closes the open file, then shows the welcome page.
void _fileClose() {
  DataFileController.to.onFileClose().then((bool closed) {
    if (closed) {
      AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeWelcomePage);
    }
  });
}

/// Shows the app's text at its normal size.
void _zoomReset() => ThemeController.to.setFontScaleTo(1);

/// Makes the app's text larger.
void _zoomIn() => ThemeController.to.fontScaleIncrease();

/// Makes the app's text smaller.
void _zoomOut() => ThemeController.to.fontScaleDecrease();
