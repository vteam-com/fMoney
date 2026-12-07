import 'package:flutter/widgets.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/center_message_widget.dart';

/// Represents side panel support.
class SidePanelSupport {
  SidePanelSupport({
    this.onDetails,
    this.onChart,
    this.onTransactions,
    this.onPnL,
    this.onAliases,
    this.onCopyToClipboard,
    this.chartOffersViewAs,
  });

  late final List<SidePanelSubViewEnum> supportedSubViews = <SidePanelSubViewEnum>[
    if (onDetails != null) SidePanelSubViewEnum.details,
    if (onChart != null) SidePanelSubViewEnum.chart,
    if (onTransactions != null) SidePanelSubViewEnum.transactions,
    if (onPnL != null) SidePanelSubViewEnum.pnl,
    if (onAliases != null) SidePanelSubViewEnum.aliases,
  ];

  int selectedCurrency = 0;

  /// Details
  Widget Function({required List<int> selectedIds})? onDetails;

  /// Returns true when the chart for the selected ids can be viewed as bars, donuts or a Sankey.
  bool Function(List<int> selectedIds)? chartOffersViewAs;

  /// Chart
  Widget Function({
    required List<int> selectedIds,
    required bool showAsNativeCurrency,
  })?
  onChart;

  /// Transactions
  Widget Function({
    required List<int> selectedIds,
    required bool showAsNativeCurrency,
  })?
  onTransactions;

  /// PnL
  Widget Function({
    required List<int> selectedIds,
    required bool showAsNativeCurrency,
  })?
  onPnL;

  /// Aliases
  Widget Function({required List<int> selectedIds})? onAliases;

  Function? onCopyToClipboard;

  /// Returns the side panel content widget for the given sub-view.
  Widget getSidePanelContent(
    SidePanelSubViewEnum subViewId,
    List<int> selectedIds,
  ) {
    switch (subViewId) {
      /// Details
      case SidePanelSubViewEnum.details:
        return onDetails!(selectedIds: selectedIds);

      /// Chart
      case SidePanelSubViewEnum.chart:
        if (onChart == null) {
          return CenterMessage(message: AppL10n.tr(AppTranslationKeys.noDataToDisplay));
        }
        return onChart!(
          selectedIds: selectedIds,
          showAsNativeCurrency: selectedCurrency == 0,
        );

      /// PnL
      case SidePanelSubViewEnum.pnl:
        if (onPnL == null) {
          return CenterMessage(message: AppL10n.tr(AppTranslationKeys.noDataToDisplay));
        }
        return onPnL!(
          selectedIds: selectedIds,
          showAsNativeCurrency: selectedCurrency == 0,
        );

      /// Aliases
      case SidePanelSubViewEnum.aliases:
        return onAliases!(selectedIds: selectedIds);

      /// Transactions
      case SidePanelSubViewEnum.transactions:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal),
          child: onTransactions!(
            selectedIds: selectedIds,
            showAsNativeCurrency: selectedCurrency == 0,
          ),
        );
    }
  }
}
