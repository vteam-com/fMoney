import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/panels/layout/side_panel_header_widget.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// How opaque the panel's tint is: enough to keep its text readable, light enough to stay glass.
const double _panelTintAlpha = 0.75;

/// A stateful widget for side panel.
class SidePanel extends StatefulWidget {
  /// Constructor
  const SidePanel({
    required this.isExpanded,
    required this.onExpanded,
    required this.selectedItems,
    // sub-views
    required this.sidePanelSupport,
    required this.getCurrencyChoices,
    required this.currencySelected,
    required this.currencySelectionChanged, // Actions
    required this.getActionButtons,
    super.key,
  });

  final int currencySelected;

  final void Function(int) currencySelectionChanged;

  final List<Widget> Function(bool) getActionButtons;

  final List<String> Function(SidePanelSubViewEnum, List<int>) getCurrencyChoices;

  final bool isExpanded;

  final void Function(bool) onExpanded;

  final ValueNotifier<List<int>> selectedItems;

  final SidePanelSupport sidePanelSupport;

  @override
  State<SidePanel> createState() => _SidePanelState();
}

class _SidePanelState extends State<SidePanel> {
  @override
  Widget build(BuildContext context) {
    final SidePanelSubViewEnum effectiveSubView = _getEffectiveSelectedSubView();
    _syncSelectedSubViewIfNeeded(effectiveSubView);

    // A floating panel of tinted Liquid Glass, inset from the window's edges, as Apple's inspectors are.
    return Padding(
      padding: const EdgeInsets.all(SizeForPadding.normal),
      child: LiquidGlass(
        radius: floatingSurfaceRadius,
        // Tinted glass: the text on it stays readable over any content.
        tint: getColorTheme(context).surfaceContainerHigh.withValues(alpha: _panelTintAlpha),
        child: ValueListenableBuilder<List<int>>(
          valueListenable: widget.selectedItems,
          builder:
              (
                BuildContext _,
                List<int> listOfSelectedItemIndex,
                _,
              ) {
                return ListenableBuilder(
                  listenable: PreferenceController.to,
                  builder: (BuildContext _, Widget? _) {
                    return Column(
                      // Collapsed, the header is centered in the glass, with the same room above and below.
                      mainAxisAlignment: widget.isExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
                      children: <Widget>[
                        Padding(
                          // Expanded, the header gets the room above it that centering gives it when collapsed.
                          padding: EdgeInsets.only(top: widget.isExpanded ? SizeForPadding.small : 0),
                          child: SidePanelHeader(
                            isExpanded: widget.isExpanded,
                            onExpanded: widget.onExpanded,

                            // SubPanel
                            sidePanelSupport: widget.sidePanelSupport,
                            subViewSelected: effectiveSubView,
                            showChartViewAs:
                                effectiveSubView == SidePanelSubViewEnum.chart &&
                                (widget.sidePanelSupport.chartOffersViewAs?.call(listOfSelectedItemIndex) ?? false),
                            subViewSelectionChanged:
                                (
                                  SidePanelSubViewEnum selected,
                                ) {
                                  PreferenceController.to.selectedSidePanelTabId = selected;
                                },

                            // Currency
                            currencyChoices: widget.getCurrencyChoices(
                              effectiveSubView,
                              listOfSelectedItemIndex,
                            ),
                            currencySelected: widget.currencySelected,
                            currentSelectionChanged: widget.currencySelectionChanged,

                            // Actions
                            actionButtons: widget.getActionButtons,
                          ),
                        ),
                        if (widget.isExpanded)
                          Expanded(
                            // Keeps the content off the glass's curved rim.
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                SizeForPadding.normal,
                                0,
                                SizeForPadding.normal,
                                SizeForPadding.normal,
                              ),
                              child: widget.sidePanelSupport.getSidePanelContent(
                                effectiveSubView,
                                listOfSelectedItemIndex,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
        ),
      ),
    );
  }

  /// Returns a supported side-panel tab for the current side panel.
  SidePanelSubViewEnum _getEffectiveSelectedSubView() {
    final SidePanelSubViewEnum selectedSubView = PreferenceController.to.selectedSidePanelTabId;
    if (widget.sidePanelSupport.supportedSubViews.contains(selectedSubView)) {
      return selectedSubView;
    }
    return SidePanelSubViewEnum.details;
  }

  /// Schedules persistence of the effective side-panel tab when needed.
  void _syncSelectedSubViewIfNeeded(SidePanelSubViewEnum effectiveSubView) {
    if (PreferenceController.to.selectedSidePanelTabId == effectiveSubView) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (PreferenceController.to.selectedSidePanelTabId != effectiveSubView) {
        PreferenceController.to.selectedSidePanelTabId = effectiveSubView;
      }
    });
  }
}
