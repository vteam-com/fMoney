// ignore: fcheck_one_class_per_file
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/shared_strings_helper.dart';

const String settingKeyCashflowView = 'keyCashflowView';
const String settingKeyBudgetViewAsIncomes = 'keyBudgetViewAsIncomes';
const String settingKeyBudgetViewAsExpenses = 'keyBudgetViewAsExpenses';
const String settingKeyDarkMode = 'themeDarkMode';
const String settingKeyTheme = 'themeColor';
const String settingKeySidePanelExpanded = 'isSidePanelExpanded';
const String settingKeySidePanelHeight = 'sidePanelHeight';
const String settingKeyDomainAccountsInfoTransactions = 'accountDetailsTransactions';
const String settingKeyFilterText = 'filterText';
const String settingKeyFiltersColumns = 'filtersColumns';

/// Preference suffix: a caption shown as a view's subtitle while the filters it was set with are unchanged.
const String settingKeyFilterCaption = 'filterCaption';
const String settingKeyIncludeClosedAccounts = 'includeClosedAccounts';
const String settingKeyMRU = 'mru';
const String settingKeyLocale = 'locale';
const String settingKeyRentalsSupport = 'rentals';
const String settingKeySelectedSidePanelTab = 'selectedSidePanelTab';
const String settingKeySelectedListItemId = 'selectedItemId';
const String settingKeySortAscending = 'sortAscending';
const String settingKeySortBy = 'sortBy';
const String settingKeyStockApiKey = 'stockServiceApiKey';
const String settingKeyTextScale = 'textScale';

/// Preference key suffix for persisted AI prompt draft text.
const String settingKeyAiPromptDraftText = 'aiPromptDraftText';
const String settingKeySidePanel = 'side_panel_';
const String settingKeyDomainAccounts = 'accounts';
const String settingKeyDomainCategories = 'categories';
const String settingKeyDomainPayees = 'payees';

/// Use when a callback/method signature requires a parameter that is currently unused.
void keepUnused([Object? value1, Object? value2, Object? value3, Object? value4]) {
  if (value1 == null && value2 == null && value3 == null && value4 == null) {
    return;
  }
}

/// Represents constants.
class Constants {
  static const int flex2x = 2;

  /// The collapsed side panel: its grabber strip, its header row, its padding and its inset from the window's bottom.
  static const int sidePanelHeightCollapsedDefault = 70;
  static const int sidePanelHeightExpandedDefault = 380;
  static int sidePanelHeightWhenCollapsed = sidePanelHeightCollapsedDefault;
  static int sidePanelHeightWhenExpanded = sidePanelHeightExpandedDefault;

  static const String defaultCurrency = SharedStrings.currencyUsd;
  static String fakeStockApiKey = 'fakeStockApiKey';
  static const double gapBetweenChannels = 14.0;
  static const Key keyAccountPicker = Key('key_account_picker');
  // Keys
  static const Key keyAddNewItem = Key('key_add_new_item');
  static const Key keyApplyAliasButton = Key('key_apply_alias_button');

  static const Key keyButtonAddTransactions = Key(
    'key_button_add_transactions',
  );

  /// The app bar's Add button, which opens the Add transactions choices.
  static const Key keyAppBarAddButton = Key('key_app_bar_add_button');
  static const Key keyButtonApplyOrDone = Key('key_button_apply_done');
  static const Key keyButtonCancel = Key('key_button_cancel');
  static const Key keyButtonEdit = Key('key_button_edit');
  static const Key keyCheckboxToggleSelectAll = Key(
    'key_checkbox_toggle_select_all',
  );
  static const Key keyCopyListToClipboardHeaderMain = Key(
    'keyCopyListToClipboardHeaderMain',
  );
  static const Key keyCopyListToClipboardHeaderSidePanel = Key(
    'keyCopyListToClipboardHeaderSidePanel',
  );
  static const Key keyDatePicker = Key('key_date_picker');
  static const Key keyDeleteSelectedItems = Key('key_delete_button');
  static const Key keyEditSelectedItems = Key('key_edit_item');
  static const Key keyFindSimilarPayeesButton = Key('key_find_similar_payees_button');
  static const Key keyItemEdit = Key('key_item_edit');
  static const Key keyMergeButton = Key('key_merge_button');
  static const Key keyMruButton = Key('key_mru_button');
  static const Key keyMultiSelectionToggle = Key('key_multi_selection_toggle');
  static const Key keyPendingChanges = Key('key_pending_changes');
  static const Key keySettingsButton = Key('key_settings_button');
  static const Key keyPlatformsButton = Key('key_platforms_button');
  static const Key keyZoomDecrease = Key('keyZoomDecrease');
  static const Key keyZoomIncrease = Key('keyZoomIncrease');
  static const Key keyZoomNormal = Key('keyZoomNormal');
  static const double minBlockHeight = 3.0;
  static String mockStockSymbol = '<not real>';
  static String routeHomePage = '/home';
  static String routePolicyPage = '/policy';
  static String routeSettingsPage = '/settings';
  static String routeInstallPlatformsPage = '/platforms';
  static String routeAboutPage = '/about';
  static String routeWelcomePage = '/welcome';
  static const double sanKeyColumnWidth = 200.0;
  static const double screenWidthLarge = 1800;
  static const double screenWidthMedium = 1200;
  static const double screenWidthSmall = 600;

  static const double targetHeight = 200.0;
  static const int httpStatusOk = 200;

  /// HTTP 401: the request's credentials (such as an API key) were refused.
  static const int httpStatusUnauthorized = 401;

  /// HTTP 403: the request is not allowed.
  static const int httpStatusForbidden = 403;

  /// HTTP 404: the requested item does not exist.
  static const int httpStatusNotFound = 404;

  /// HTTP 409: the request conflicts with the server's state; TwelveData answers it when the API credits run out.
  static const int httpStatusConflict = 409;

  /// Longest wait for a web request (stock prices, GitHub releases) before giving up.
  static const Duration httpRequestTimeout = Duration(seconds: 30);
  static String untitledFileName = 'Untitled';
}

/// The app's only spacing scale: use it for every padding, margin, gap and `spacing:`.
///
/// Apple's grid: multiples of 4 points (2 for hairline nudges). [normal] (8) separates related controls, [large] (12)
/// separates buttons in a row, and [huge] (20) is the margin from a window, sheet or alert edge to its content.
class SizeForPadding {
  static const double nano = 2;
  static const double small = 4;
  static const double medium = 6;
  static const double normal = 8;
  static const double large = 12;
  static const double huge = 20;
  static const double massive = 32;
  static const double giant = 48;
}

/// The app's only corner-radius scale: one radius per kind of surface, so siblings always agree.
class SizeForRadius {
  /// Small marks inside content: checkboxes, color swatches, tags, tooltips, chart bars.
  static const double small = 4;

  /// Apple's content corner: cards and grouped lists, banners, snack bars, highlighted rows, multi-line text fields.
  static const double card = 10;

  /// Surfaces floating over the page: dialogs, sheets, popup menus, side panels, chat bubbles.
  static const double floating = 14;

  /// Controls: a radius past half the height of any control, clamped to a capsule, as Apple's Liquid Glass controls
  /// (buttons, pop-up buttons, segmented controls, search and single-line text fields).
  static const double capsule = 999;
}

/// Represents common animation and delay durations in milliseconds.
class DurationInMs {
  static const int quick = 100;

  /// How long a Liquid Glass control (switch, slider, segmented control, glass knob) takes to slide, swell or settle.
  static const int glassControl = 220;
  static const int normal = 300;
  static const int slow = 500;
}

/// Represents default window dimensions.
class SizeForWindow {
  static const double desktopWidth = 800;
  static const double desktopHeight = 600;
}

/// The app's only font-size scale, for text that overrides the theme's sizes.
class SizeForText {
  static const double nano = 8;
  static const double tiny = 10;
  static const double small = 12;
  static const double medium = 14;
  static const double large = 20;
}

/// Font features for numbers in tables, totals and dates: the system font's tabular figures, so digits line up in
/// columns as they do in Apple's apps, with no separate monospaced font.
const List<FontFeature> tabularFigures = <FontFeature>[FontFeature.tabularFigures()];

/// The app's only icon-size scale, for icons that override the theme's size.
class SizeForIcon {
  static const double small = 16;
  static const double medium = 20;
  static const double large = 48;
}

/// Represents int values.
class IntValues {
  static const int minBitCount = 1;
  static const int maxBitCount = 64;

  /// Returns maximum signed integer value for specified bit count.
  static int maxSigned(int bitCount) {
    RangeError.checkValueInInterval(bitCount, minBitCount, maxBitCount);
    return (1 << (bitCount - 1)) - 1;
  }

  /// Returns minimum signed integer value for specified bit count.
  static int minSigned(int bitCount) {
    RangeError.checkValueInInterval(bitCount, minBitCount, maxBitCount);
    return -1 << (bitCount - 1);
  }
}

enum ViewId {
  viewCashFlow,
  viewEvents,
  viewAccounts,
  viewCategories,
  viewPayees,
  viewAliases,
  viewTransactions,
  viewTransfers,
  viewInvestments,
  viewStocks,
  viewRentals,
  viewAI,
  viewPolicy,
}

enum SidePanelSubViewEnum { details, chart, transactions, pnl, aliases }

enum CashflowViewAs { sankey, netWorthOverTime, budget, trend, distribution }

/// How the cash flow Distribution view groups the accounts when they hold several currencies: by account type, each
/// split by currency, or by currency, each split by account type.
enum DistributionGroupBy { type, currency }

enum BudgetViewAs { list, chart, recurrences, suggestions }

/// How the Chart tab of the side panel draws a breakdown by name: bars, donuts or a Sankey.
enum ChartViewAs { bar, pie, sankey }

extension ViewExtension on ViewId {
  /// Returns preference ID for the view with specified suffix.
  String getViewPreferenceId(String suffix) {
    // ignore: unnecessary_this
    return '${this.name.toLowerCase()}_$suffix';
  }

  /// Returns the IconData for the view.
  IconData getIconData() {
    switch (this) {
      case ViewId.viewCashFlow:
        return CupertinoIcons.chart_bar_square;
      case ViewId.viewAccounts:
        return CupertinoIcons.creditcard;
      case ViewId.viewCategories:
        return CupertinoIcons.square_grid_2x2;
      case ViewId.viewPayees:
        return CupertinoIcons.person_3;
      case ViewId.viewAliases:
        return CupertinoIcons.person_crop_circle_badge_checkmark;
      case ViewId.viewTransactions:
        return CupertinoIcons.doc_plaintext;
      case ViewId.viewTransfers:
        return CupertinoIcons.arrow_right_arrow_left;
      case ViewId.viewInvestments:
        return CupertinoIcons.graph_square;
      case ViewId.viewStocks:
        return CupertinoIcons.chart_bar_alt_fill;
      case ViewId.viewRentals:
        return CupertinoIcons.building_2_fill;
      case ViewId.viewEvents:
        return CupertinoIcons.calendar;
      case ViewId.viewPolicy:
        return CupertinoIcons.shield;
      case ViewId.viewAI:
        return CupertinoIcons.sparkles;
    }
  }

  /// Returns an Icon widget for the view.
  Icon getIcon() {
    return Icon(getIconData());
  }
}

/// Represents my keys.
class MyKeys {
  static const Key keyHeaderFilterTextInput = Key('key_header_filter_input');
}
