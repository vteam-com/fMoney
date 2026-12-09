import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/views/imports/import_wizard_view.dart';
import 'package:money/widgets/components/app_update_banner_widget.dart';

/// Runs the app-level [command] (one of the `Constants.command*` values), whichever menu it came from:
/// the toolbar's file and settings menus, or the macOS menu bar.
void runAppCommand(int command) {
  switch (command) {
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
    case Constants.commandSettings:
      AppRouter.pushNamed<dynamic>(Constants.routeSettingsPage);
      break;
    case Constants.commandInstallPlatforms:
      AppRouter.pushNamed<dynamic>(Constants.routeInstallPlatformsPage);
      break;
    case Constants.commandCheckForUpdates:
      checkForAppUpdate(fromMenu: true);
      break;
    case Constants.commandAbout:
      AppRouter.pushNamed<dynamic>(Constants.routeAboutPage);
      break;
    default:
      AppLogger.warning(
        module: 'app_commands_helper',
        operation: 'runAppCommand',
        message: 'Unhandled menu command: $command',
      );
  }
}
