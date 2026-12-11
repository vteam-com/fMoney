import 'dart:io' show Platform;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/home/ai/suggestions/suggestions_badge_widget.dart';
import 'package:money/views/shell/app_sidebar_widget.dart';
import 'package:money/views/shell/navigation_item_model.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

// Exports
export 'package:material_ui/material_ui.dart';
export 'package:money/widgets/pure/scale_down_widget.dart';

const double _tabBarIconSize = 24.0;

/// The app's main navigation: Apple's sidebar when [orientation] is vertical, else Apple's tab bar as a floating
/// Liquid Glass capsule.
class MyNavigationBar extends StatelessWidget {
  const MyNavigationBar({
    super.key,
    required this.orientation,
    required this.selectedView,
    required this.onSelected,
  });

  final void Function(ViewId) onSelected;
  final Axis orientation;

  /// The view shown now; it may have no destination (for example Policy, or Rentals when disabled).
  final ViewId selectedView;

  @override
  Widget build(BuildContext context) {
    final List<MyNavigationItem> items = getAppBarDestinations();
    final int? selectedIndex = getSelectedIndex(items);
    if (orientation == Axis.vertical) {
      return AppSidebar(
        items: items,
        selectedIndex: selectedIndex,
        showLabels: context.isWidthLarge,
        onSelected: (int index) => onSelected(items[index].viewId),
      );
    }
    // The capsule floats above the home indicator, so the safe area goes around it, not inside it.
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(SizeForPadding.normal),
        child: LiquidGlass(
          radius: liquidGlassCapsuleRadius,
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: _GlassTabBar(
              // the bar cannot show "no selection", so a view without a destination highlights the first one
              currentIndex: selectedIndex ?? 0,
              onTap: (int index) => onSelected(items[index].viewId),
              iconSize: _tabBarIconSize,
              activeColor: getColorTheme(context).primary,
              // The glass is the bar's background and edge.
              backgroundColor: CupertinoColors.transparent,
              border: null,
              items: <BottomNavigationBarItem>[
                for (final MyNavigationItem item in items)
                  BottomNavigationBarItem(
                    icon: Tooltip(key: item.key, message: item.tooltip, child: item.icon),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Returns list of navigation items for app bar destinations.
  List<MyNavigationItem> getAppBarDestinations() {
    final List<MyNavigationItem> appBarDestinations = <MyNavigationItem>[
      MyNavigationItem(
        viewId: ViewId.viewCashFlow,
        label: AppL10n.tr(AppTranslationKeys.navCashflow),
        tooltip: AppL10n.tr(AppTranslationKeys.navCashflowTooltip),
        icon: ViewId.viewCashFlow.getIcon(),
      ),
      MyNavigationItem(
        viewId: ViewId.viewEvents,
        label: AppL10n.tr(AppTranslationKeys.navEvents),
        tooltip: AppL10n.tr(AppTranslationKeys.navEventsTooltip),
        icon: ViewId.viewEvents.getIcon(),
      ),
      MyNavigationItem(
        viewId: ViewId.viewAccounts,
        label: AppL10n.tr(AppTranslationKeys.navAccounts),
        tooltip: AppL10n.tr(AppTranslationKeys.navAccountsTooltip),
        icon: ViewId.viewAccounts.getIcon(),
      ),
      MyNavigationItem(
        viewId: ViewId.viewCategories,
        label: AppL10n.tr(AppTranslationKeys.navCategories),
        tooltip: AppL10n.tr(AppTranslationKeys.navCategoriesTooltip),
        icon: ViewId.viewCategories.getIcon(),
      ),
      MyNavigationItem(
        viewId: ViewId.viewPayees,
        label: AppL10n.tr(AppTranslationKeys.navPayees),
        tooltip: AppL10n.tr(AppTranslationKeys.navPayeesTooltip),
        icon: ViewId.viewPayees.getIcon(),
      ),
      MyNavigationItem(
        viewId: ViewId.viewAliases,
        label: AppL10n.tr(AppTranslationKeys.navAliases),
        tooltip: AppL10n.tr(AppTranslationKeys.navAliasesTooltip),
        icon: ViewId.viewAliases.getIcon(),
      ),
      MyNavigationItem(
        viewId: ViewId.viewTransactions,
        label: AppL10n.tr(AppTranslationKeys.navTransactions),
        tooltip: AppL10n.tr(AppTranslationKeys.navTransactionsTooltip),
        icon: ViewId.viewTransactions.getIcon(),
      ),
      MyNavigationItem(
        viewId: ViewId.viewTransfers,
        label: AppL10n.tr(AppTranslationKeys.navTransfers),
        tooltip: AppL10n.tr(AppTranslationKeys.navTransfersTooltip),
        icon: ViewId.viewTransfers.getIcon(),
      ),
      MyNavigationItem(
        viewId: ViewId.viewInvestments,
        label: AppL10n.tr(AppTranslationKeys.navInvestments),
        tooltip: AppL10n.tr(AppTranslationKeys.navInvestmentsTooltip),
        icon: ViewId.viewInvestments.getIcon(),
      ),
      MyNavigationItem(
        viewId: ViewId.viewStocks,
        label: AppL10n.tr(AppTranslationKeys.navStocks),
        tooltip: AppL10n.tr(AppTranslationKeys.navStocksTooltip),
        icon: ViewId.viewStocks.getIcon(),
      ),
      if (PreferenceController.to.includeRentalManagement)
        MyNavigationItem(
          viewId: ViewId.viewRentals,
          label: AppL10n.tr(AppTranslationKeys.navRentals),
          tooltip: AppL10n.tr(AppTranslationKeys.navRentalsTooltip),
          icon: ViewId.viewRentals.getIcon(),
        ),

      if (!kIsWeb && (Platform.isMacOS || Platform.isWindows))
        MyNavigationItem(
          viewId: ViewId.viewAI,
          label: AppL10n.tr(AppTranslationKeys.aiAssistant),
          tooltip: AppL10n.tr(AppTranslationKeys.navAiAssistantTooltip),
          icon: SuggestionsBadge(child: ViewId.viewAI.getIcon()),
        ),
    ];

    return appBarDestinations;
  }

  /// Returns the position of [selectedView] among [items], or null when that view has no destination.
  int? getSelectedIndex(List<MyNavigationItem> items) {
    final int index = items.indexWhere((MyNavigationItem item) => item.viewId == selectedView);
    return index < 0 ? null : index;
  }
}

/// Apple's tab bar on Liquid Glass: its background is clear, and it reports itself opaque so it does not add a blur of
/// its own under the glass (a [CupertinoTabBar] with a clear background blurs what is behind it, the costliest thing
/// it could paint, and here only a flat color).
class _GlassTabBar extends CupertinoTabBar {
  const _GlassTabBar({
    required super.items,
    super.onTap,
    super.currentIndex,
    super.backgroundColor,
    super.activeColor,
    super.iconSize,
    super.border,
  });

  @override
  bool opaque(BuildContext context) => true;
}
