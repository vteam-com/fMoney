import 'package:flutter/foundation.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/state/preferences_controller.dart';

/// Which view the app shows, and jumps to a view with its filters and selection already set.
class NavigationController extends ChangeNotifier {
  /// Creates the app's navigation; [preferences] keeps the filters and selection each view restores when shown.
  NavigationController({required this.preferences}) {
    NavigationController.instance = this;
  }

  /// Where each view's filters and selection are kept, so a jump can set them before the view shows.
  final PreferenceController preferences;

  /// The view shown.
  ViewId currentView = ViewId.viewCashFlow;

  /// Global access to the live app navigation.
  static NavigationController? instance;

  /// Returns the live app navigation, creating it over [PreferenceController.to] when there is none yet.
  static NavigationController get to => instance ??= NavigationController(preferences: PreferenceController.to);

  /// Returns the preference key of the row last selected in the side panel lists of [viewId].
  static String sidePanelSelectionKey(ViewId viewId) =>
      viewId.getViewPreferenceId(settingKeySidePanel + settingKeySelectedListItemId);

  /// Shows [view].
  void setView(ViewId view) {
    currentView = view;
    notifyListeners();
  }

  /// Navigates to [viewId] with [selectedId] selected, replacing its text and column filters with
  /// [textFilter] and [columnFilters] (none when null), so a stale filter can't hide the item jumped to.
  /// A non-empty [caption] says what these filters show; the view displays it as its subtitle until they change.
  Future<void> jumpToView({
    required ViewId viewId,
    required int selectedId,
    String textFilter = '',
    FieldFilters? columnFilters,
    String caption = '',
  }) async {
    // First set all filters on the destination view
    await preferences.setString(viewId.getViewPreferenceId(settingKeyFilterText), textFilter);
    await preferences.setString(
      viewId.getViewPreferenceId(settingKeyFiltersColumns),
      columnFilters?.toJsonString() ?? '',
    );
    await preferences.setString(viewId.getViewPreferenceId(settingKeyFilterCaption), caption);

    // Set the last selected item, in order to have it selected when the view changes
    if (selectedId != -1) {
      await preferences.setInt(viewId.getViewPreferenceId(settingKeySelectedListItemId), selectedId);
    }

    // Change to the requested view
    setView(viewId);
  }
}
