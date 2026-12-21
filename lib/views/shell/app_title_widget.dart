import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/screen_width_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/helpers/mru_dropdown_widget.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/views/panels/layout/pending_changes_badge_widget.dart';
import 'package:money/widgets/components/reveal_content_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

// Exports
export 'package:money/shared/domain/data_facade.dart';

const double _revealIconOpacity = 0.8;

/// Width of the title slot from which the net worth and the file path fit side by side on one line.
const double _singleLineMinWidth = 720;

/// A stateless widget for app title.
class AppTitle extends StatelessWidget {
  AppTitle({super.key}) {
    netWorth = Data().getNetWorth();
  }
  late final AmountModel netWorth;

  /// Builds the app title widget including net worth reveal and MRU dropdown.
  @override
  Widget build(BuildContext context) {
    final DataFileController dataController = DataFileController.to;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (context.isWidthSmall) {
          return _buildCompactTitle(context, dataController);
        }
        if (constraints.maxWidth >= _singleLineMinWidth) {
          return _buildSingleLineTitle(context, dataController);
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IntrinsicWidth(child: _buildNetWorthToggle(context)),
                gapMedium(),
                buildPendingChangesBadge(dataController),
              ],
            ),
            const MruDropdown(twoLines: false),
          ],
        );
      },
    );
  }

  /// Builds the compact app title layout for small-width surfaces.
  Widget _buildCompactTitle(
    BuildContext context,
    DataFileController dataController,
  ) {
    return Row(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            reverse: true,
            scrollDirection: Axis.horizontal,
            child: IntrinsicWidth(child: _buildNetWorthToggle(context)),
          ),
        ),
        gapMedium(),
        buildPendingChangesBadge(dataController),
      ],
    );
  }

  /// Builds the net worth reveal/toggle widget.
  Widget _buildNetWorthToggle(BuildContext context) {
    return RevealContent(
      textForClipboard: netWorth.toString(),
      widgets: <Widget>[
        _buildRevealContentOption(context, 'fMoney', true),
        _buildRevealContentOption(context, netWorth.toShortHand(), false),
        _buildRevealContentOption(context, netWorth.toString(), false),
      ],
    );
  }

  /// Builds the wide app title layout: net worth and pending changes on the left, the file path centered in the rest.
  Widget _buildSingleLineTitle(
    BuildContext context,
    DataFileController dataController,
  ) {
    return Row(
      children: <Widget>[
        IntrinsicWidth(child: _buildNetWorthToggle(context)),
        gapMedium(),
        buildPendingChangesBadge(dataController),
        gapMedium(),
        const Expanded(child: Center(child: MruDropdown())),
      ],
    );
  }
}

/// Builds a single reveal option row for [RevealContent].
Widget _buildRevealContentOption(
  BuildContext context,
  String text,
  bool hidden,
) {
  final Color color = getColorTheme(context).onSurface;
  final TextStyle textStyle = TextStyle(
    fontSize: SizeForText.medium,
    color: color,
  );

  return Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: <Widget>[
      Text(text, style: textStyle),
      gapMedium(),
      Opacity(
        opacity: _revealIconOpacity,
        child: Icon(
          hidden ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
          size: SizeForIcon.small,
          color: color,
        ),
      ),
    ],
  );
}
