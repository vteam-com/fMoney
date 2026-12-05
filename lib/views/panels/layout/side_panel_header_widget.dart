import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/panels/layout/side_panel_sub_view_helper.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

const double _smallDeviceMaxWidth = 500.0;
const int _currencyIndexPrimary = 0;
const int _currencyIndexSecondary = 1;

/// Narrower than this, the chart type selector shows icons only.
const double _chartViewAsLabelsMinWidth = 1150.0;

/// Narrower than this, the sub-view selector shows icons only.
const double _subViewLabelsMinWidth = 800.0;

/// A stateless widget for side panel header.
class SidePanelHeader extends StatelessWidget {
  /// Constructor
  const SidePanelHeader({
    required this.isExpanded,
    required this.onExpanded, // SubView
    required this.subViewSelected,
    required this.showChartViewAs,
    required this.subViewSelectionChanged, // Currency
    required this.currencyChoices,
    required this.currencySelected,
    required this.currentSelectionChanged,
    required this.sidePanelSupport,
    required this.actionButtons,
    super.key,
  });
  final List<Widget> Function(bool) actionButtons;
  final List<String> currencyChoices;
  final int currencySelected;
  final void Function(int) currentSelectionChanged;
  final bool isExpanded;
  final void Function(bool) onExpanded;

  /// True to offer the Bar | Pie | Sankey selector next to the sub-view selector.
  final bool showChartViewAs;
  final SidePanelSupport sidePanelSupport;
  final SidePanelSubViewEnum subViewSelected;
  final void Function(SidePanelSubViewEnum) subViewSelectionChanged;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return InkWell(
          onTap: () {
            onExpanded(!isExpanded);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.medium),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: <Widget>[
                _buildExpando(),
                // Scrolls rather than overflows when even the icons do not fit
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        _buildViewSelections(context, constraints),
                        if (showChartViewAs) ...<Widget>[gapLarge(), _buildChartViewAs(context, constraints)],
                      ],
                    ),
                  ),
                ),
                gapMedium(),
                IntrinsicWidth(child: Row(children: actionButtons(true))),
                gapMedium(),
                _buildCurrencySelections(context, constraints),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Builds the Bar | Pie | Sankey selector, as icons with tooltips when the header is narrow.
  Widget _buildChartViewAs(BuildContext context, BoxConstraints constraints) {
    final bool iconsOnly = constraints.maxWidth < _chartViewAsLabelsMinWidth;
    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        for (final ChartViewAs viewAs in ChartViewAs.values)
          ButtonSegment<int>(
            value: viewAs.index,
            icon: Icon(_chartViewAsIcon(viewAs)),
            label: iconsOnly ? null : Text(AppL10n.tr(_chartViewAsLabelKey(viewAs))),
            tooltip: iconsOnly ? AppL10n.tr(_chartViewAsLabelKey(viewAs)) : null,
          ),
      ],
      selectedId: PreferenceController.to.chartViewAs.index,
      // Icons alone need to stay visible: the check mark would replace the selected one
      showSelectedIcon: iconsOnly ? false : null,
      onSelectionChanged: (int index) => PreferenceController.to.setChartViewAs(ChartViewAs.values[index]),
    );
  }

  /// Builds the currency selector used by side panel chart/transaction subviews.
  Widget _buildCurrencySelections(BuildContext context, BoxConstraints constraints) {
    final bool smallDevice = constraints.maxWidth < _smallDeviceMaxWidth;

    // this feature is only valid for SubView [Chart|Transaction]
    if (currencyChoices.isEmpty) {
      return const SizedBox();
    }

    if (currencyChoices.length == 1) {
      return buildCurrencyWidget(currencyChoices[0]);
    }

    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        ButtonSegment<int>(
          value: _currencyIndexPrimary,
          label: smallDevice
              ? Text(currencyChoices[_currencyIndexPrimary])
              : buildCurrencyWidget(currencyChoices[_currencyIndexPrimary]),
        ),
        ButtonSegment<int>(
          value: _currencyIndexSecondary,
          label: smallDevice
              ? Text(currencyChoices[_currencyIndexSecondary])
              : buildCurrencyWidget(currencyChoices[_currencyIndexSecondary]),
        ),
      ],
      selectedId: currencySelected,
      onSelectionChanged: (int newSelection) {
        currentSelectionChanged(newSelection);
      },
    );
  }

  /// Builds the expand/collapse button for the side panel.
  Widget _buildExpando() {
    return MyIconButton(
      key: Constants.keySidePanelExpando,
      onPressed: () {
        onExpanded(!isExpanded);
      },
      icon: isExpanded ? Icons.expand_more : Icons.expand_less,
      tooltip: AppL10n.tr(AppTranslationKeys.sidePanelExpandCollapseTooltip),
    );
  }

  /// Builds the segmented selector used to switch between supported side panel subviews.
  Widget _buildViewSelections(BuildContext context, BoxConstraints constraints) {
    if (sidePanelSupport.supportedSubViews.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool smallDevice = ThemeController.to.isDeviceWidthSmall || constraints.maxWidth < _subViewLabelsMinWidth;

    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        for (final SidePanelSubViewEnum subView in sidePanelSupport.supportedSubViews)
          ButtonSegment<int>(
            value: subView.index,
            label: smallDevice ? null : Text(AppL10n.tr(subView.labelKey)),
            tooltip: smallDevice ? AppL10n.tr(subView.labelKey) : null,
            icon: Icon(subView.iconData),
          ),
      ],
      selectedId: subViewSelected.index,
      showSelectedIcon: smallDevice ? false : null,
      onSelectionChanged: (int newSelection) {
        if (!isExpanded) {
          onExpanded(true);
        }
        subViewSelectionChanged(SidePanelSubViewEnum.values[newSelection]);
      },
    );
  }

  /// Returns the icon of [viewAs].
  static IconData _chartViewAsIcon(ChartViewAs viewAs) => switch (viewAs) {
    ChartViewAs.bar => Icons.bar_chart,
    ChartViewAs.pie => Icons.donut_large,
    ChartViewAs.sankey => Icons.alt_route,
  };

  /// Returns the translation key of the name of [viewAs].
  static String _chartViewAsLabelKey(ChartViewAs viewAs) => switch (viewAs) {
    ChartViewAs.bar => AppTranslationKeys.chartViewBar,
    ChartViewAs.pie => AppTranslationKeys.chartViewPie,
    ChartViewAs.sankey => AppTranslationKeys.sankey,
  };
}
