import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/panels/layout/side_panel_header_widget.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/widgets/pure/grabber_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// The panel's corners.
const BorderRadius _panelCorners = BorderRadius.all(Radius.circular(floatingSurfaceRadius));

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

    // A rounded panel inset from the window's edges, beside the main view rather than over it: an opaque gradient,
    // not glass, so its own controls (segment groups, buttons) wear the Liquid Glass.
    final ColorScheme colors = getColorTheme(context);
    // No room on top: the view above it keeps the gap.
    return Padding(
      padding: const EdgeInsets.fromLTRB(SizeForPadding.normal, 0, SizeForPadding.normal, SizeForPadding.normal),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: _panelCorners,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[colors.surfaceContainerHighest, colors.surfaceContainerHigh],
          ),
        ),
        child: ClipRRect(
          borderRadius: _panelCorners,
          // List tiles and ink in the panel paint on this, above the gradient.
          child: Material(
            type: MaterialType.transparency,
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
                        // The room on top is the view's grabber's, which it draws over the panel.
                        return Padding(
                          padding: const EdgeInsets.only(top: grabberStripHeight),
                          child: Column(
                            // Collapsed, the header is centered in the panel, with the same room above and below.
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
                                      (widget.sidePanelSupport.chartOffersViewAs?.call(listOfSelectedItemIndex) ??
                                          false),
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
                                  // Room on the sides only: scrolling content runs to the panel's bottom edge, which
                                  // clips it, rather than stopping short of it in mid-air.
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal),
                                    child: widget.sidePanelSupport.getSidePanelContent(
                                      effectiveSubView,
                                      listOfSelectedItemIndex,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  },
            ),
          ),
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
