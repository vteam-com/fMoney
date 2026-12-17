import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/data_source_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/pickers/picker_panel.dart';
import 'package:money/widgets/pickers/token_text_widget.dart';
import 'package:money/widgets/pure/pop_up_button_face_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:path/path.dart' as p;

const double _mruDropdownWidth = 600.0;
const double _timestampOpacity = 0.5;

/// The name of the open file as Apple's pop-up button, opening the recent files to load another, beside how long ago
/// the file was saved.
class MruDropdown extends StatelessWidget {
  const MruDropdown({super.key});

  /// Builds the MRU file dropdown and loads the selected file.
  @override
  Widget build(BuildContext context) {
    final TokenTextStyle tokenStyle = TokenTextStyle(
      separator: p.separator,
      separatorPaddingLeft: SizeForPadding.nano,
      separatorPaddingRight: SizeForPadding.nano,
    );
    final AppServices services = AppScope.of(context);
    final PreferenceController preferenceController = services.preferenceController;
    final DataFileController dataController = DataFileController.to;

    return SingleChildScrollView(
      reverse: true,
      scrollDirection: Axis.horizontal,
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[
          preferenceController,
          dataController.currentLoadedFileName,
          dataController.currentLoadedFileDateTime,
        ]),
        builder: (BuildContext context, Widget? _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: <Widget>[
              InkWell(
                key: Constants.keyMruButton,
                onTap: () {
                  showPopupSelection(
                    context: context,
                    title: AppL10n.tr(AppTranslationKeys.recentFiles),
                    showLetterPicker: false,
                    tokenTextStyle: tokenStyle,
                    rightAligned: true,
                    width: _mruDropdownWidth,
                    items: preferenceController.mru,
                    selectedItem: '',
                    onSelected:
                        (
                          String selectedTextRepresentingFileNamePath,
                        ) async {
                          final DataSource dataSource = DataSource(
                            filePath: selectedTextRepresentingFileNamePath,
                          );
                          // Like File > Open: a file that failed to load (moved, deleted) must not land on Home.
                          if (await DataFileController.to.loadFileFromPath(dataSource)) {
                            AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeHomePage);
                          }
                        },
                  );
                },
                customBorder: const StadiumBorder(),
                // Apple's pop-up button, like the app's other menus
                child: PopUpButtonFace(
                  text: dataController.currentLoadedFileName.value,
                  content: TokenText(dataController.currentLoadedFileName.value, style: tokenStyle),
                ),
              ),
              _buildTimeStampOfFile(
                dataController.currentLoadedFileDateTime.value,
              ),
            ],
          );
        },
      ),
    );
  }

  /// Builds a relative timestamp label for the currently loaded file.
  Widget _buildTimeStampOfFile(DateTime? dataSourceTimeStamp) {
    if (dataSourceTimeStamp == null) {
      return const SizedBox();
    } else {
      return Tooltip(
        message: dateToDateTimeString(dataSourceTimeStamp),
        child: Opacity(
          opacity: _timestampOpacity,
          child: Text(
            getElapsedTime(dataSourceTimeStamp),
            textAlign: TextAlign.left,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: SizeForText.small, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
  }
}
