import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/models/data_source_model.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:path/path.dart' as p;

/// Share of a one-line title's width the name gets, against one for the subtitle.
const int _nameFlex = 3;

/// Separates the folder from the age in the subtitle.
const String _subtitleSeparator = '  ·  ';

/// The open file as a macOS document window titles itself: its name with a small chevron, over a dimmer subtitle of its
/// folder and how long ago it was saved; the full path and the exact save time are in the tooltip. It opens the recent
/// files as Apple's Open Recent menu, each under its folder's path, the open file checked, to load another.
class MruDropdown extends StatelessWidget {
  /// Creates the title; [twoLines] puts the subtitle under the name rather than after it.
  const MruDropdown({super.key, this.twoLines = true});

  /// Whether the subtitle goes under the name (a title bar with room) or after it on the same line (a stacked title).
  final bool twoLines;

  /// Builds the file title and loads the recent file chosen from its menu.
  @override
  Widget build(BuildContext context) {
    final AppServices services = AppScope.of(context);
    final PreferenceController preferenceController = services.preferenceController;
    final DataFileController dataController = DataFileController.to;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        preferenceController,
        dataController.currentLoadedFileName,
        dataController.currentLoadedFileDateTime,
      ]),
      builder: (BuildContext context, Widget? _) {
        final String filePath = dataController.currentLoadedFileName.value;
        final DateTime? savedAt = dataController.currentLoadedFileDateTime.value;
        final List<String> recentFiles = preferenceController.mru;
        // Apple's Open Recent: each file by name under its folder's path in small dimmed type, a checkmark on the open
        // one
        return MyDropdown<String>(
          key: Constants.keyMruButton,
          value: filePath,
          items: <String, String>{for (final String path in recentFiles) path: p.basename(path)},
          itemCaptions: <String, String>{for (final String path in recentFiles) path: p.dirname(path)},
          tooltip: <String>[
            filePath,
            if (savedAt != null) dateToDateTimeString(savedAt),
          ].join(SharedStrings.lineFeed),
          onChanged: (String path) async {
            // Like File > Open: a file that failed to load (moved, deleted) must not land on Home.
            if (path != filePath && await DataFileController.to.loadFileFromPath(DataSource(filePath: path))) {
              AppRouter.pushNamedAndRemoveUntil<dynamic>(Constants.routeHomePage);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.medium, vertical: SizeForPadding.nano),
            child: _buildTitle(context, filePath, savedAt),
          ),
        );
      },
    );
  }

  /// Lays out the name with its chevron and the subtitle, under it or after it as [twoLines] says.
  Widget _buildTitle(BuildContext context, String filePath, DateTime? savedAt) {
    final Color secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final Widget name = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Flexible(
          child: Text(
            p.basename(filePath),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: SizeForText.medium, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: SizeForPadding.small),
        Icon(CupertinoIcons.chevron_down, size: SizeForText.tiny, color: secondary),
      ],
    );
    final String subtitle = _subtitle(filePath, savedAt);
    if (subtitle.isEmpty) {
      return name;
    }
    final Widget detail = Text(
      subtitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: SizeForText.tiny, color: secondary),
    );
    if (twoLines) {
      return Column(mainAxisSize: MainAxisSize.min, children: <Widget>[name, detail]);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // the name gets most of the room, as it is what tells the files apart
        Flexible(flex: _nameFlex, child: name),
        const SizedBox(width: SizeForPadding.medium),
        Flexible(child: detail),
      ],
    );
  }

  /// The name of the folder holding [filePath], empty for a bare name such as Untitled.
  static String _folderOf(String filePath) => p.dirname(filePath) == '.' ? '' : p.basename(p.dirname(filePath));

  /// The folder holding [filePath] and how long ago it was [savedAt], whichever are known.
  static String _subtitle(String filePath, DateTime? savedAt) {
    return <String>[
      _folderOf(filePath),
      getElapsedTime(savedAt),
    ].where((String part) => part.isNotEmpty).join(_subtitleSeparator);
  }
}
