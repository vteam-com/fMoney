// ignore: fcheck_dead_code
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';
import 'package:money/widgets/state/preferences_controller.dart';

/// Represents themes.
class _Themes {
  /// Available primary seed colors for the application theme.
  static final List<Color> themeAsColors = <Color>[
    Colors.deepPurple,
    Colors.blue,
    Colors.teal,
    Colors.green,
    Colors.yellow,
    Colors.orange,
    Colors.pink,
  ];
}

const int _defaultThemeIndex = 0;
const double _fontScaleStep = 0.10;
const int _fontScalePercentFactor = 100;
const double _fontScalePercentDivisor = 100.0;
const int _fontScaleMinPercent = 40;
const int _fontScaleMaxPercent = 400;
const double _appWindowHeight = 900.0;

/// Width of the border the theme draws around every floating surface: dialogs, popup menus, date pickers, bottom sheets.
const double floatingSurfaceBorderWidth = 2;

/// Controller for managing app theme settings including:
/// - Light/dark mode switching
/// - Primary color scheme selection
/// - Device width responsive breakpoints
/// - Font scaling
/// - Window size management
/// - Theme persistence
class ThemeController extends ChangeNotifier {
  ThemeController() {
    ThemeController.instance = this;
  }

  int colorSelected = _defaultThemeIndex;
  bool isDarkTheme = false;
  bool isDeviceWidthLarge = false;
  bool isDeviceWidthMedium = true;
  bool isDeviceWidthSmall = false;
  Color primaryColor = Colors.grey;
  PreferenceController? _preferenceController;

  /// Global access to the live theme controller.
  static ThemeController? instance;

  /// Attaches the preference controller dependency needed for theme persistence.
  void attachPreferenceController(PreferenceController preferenceController) {
    _preferenceController = preferenceController;
    loadThemeFromPreferences();
  }

  //--------------------------------------------------------
  // Font scaling

  /// Adjusts the global font scale by [delta] and persists it.
  void adjustFontScale(double delta) {
    final double newScale = PreferenceController.to.textScale + delta;
    setFontScaleTo(newScale);
  }

  /// Increases the global font scale by one step.
  void fontScaleIncrease() => adjustFontScale(_fontScaleStep);

  /// Decreases the global font scale by one step.
  void fontScaleDecrease() => adjustFontScale(-_fontScaleStep);

  /// Loads theme mode and color index from persisted preferences.
  Future<void> loadThemeFromPreferences() async {
    final PreferenceController preferenceController = _preferences;
    if (!preferenceController.isReady) {
      await preferenceController.init();
    }
    isDarkTheme = preferenceController.getBool(
      settingKeyDarkMode,
      false,
    );
    colorSelected = preferenceController.getInt(settingKeyTheme, _defaultThemeIndex);
    updateTheme();
  }

  /// Persists theme mode and color index to preferences.
  Future<void> saveThemeToPreferences() async {
    _preferences.setBool(settingKeyDarkMode, isDarkTheme);
    _preferences.setInt(settingKeyTheme, colorSelected);
  }

  /// Sets the app window size to the predefined small width.
  void setAppSizeToSmall() => MyWindowManager.setAppWindowSize(Constants.screenWidthSmall, _appWindowHeight);

  /// Sets the app window size to the predefined medium width.
  void setAppSizeToMedium() => MyWindowManager.setAppWindowSize(Constants.screenWidthMedium, _appWindowHeight);

  /// Sets the app window size to the predefined large width.
  void setAppSizeToLarge() => MyWindowManager.setAppWindowSize(Constants.screenWidthLarge, _appWindowHeight);

  /// Attempts to set the global font scale to [newScale] and persists it.
  bool setFontScaleTo(double newScale) {
    final int cleanValue = (newScale * _fontScalePercentFactor).round();
    if (isBetweenOrEqual(cleanValue, _fontScaleMinPercent, _fontScaleMaxPercent)) {
      PreferenceController.to.textScale = cleanValue / _fontScalePercentDivisor;

      return true;
    }
    return false;
  }

  /// Sets the active theme color by [index] and persists the choice.
  void setThemeColor(int index) {
    colorSelected = index;
    primaryColor = themeData.colorScheme.primary;
    saveThemeToPreferences();
    updateTheme();
  }

  /// Returns the current theme data (light or dark) based on the mode.
  ThemeData get themeData => isDarkTheme ? themeDataDark : themeDataLight;

  /// The attached preference controller, else the app-wide one; used to both load and save the theme.
  PreferenceController get _preferences => _preferenceController ?? PreferenceController.to;

  /// Ensures [colorSelected] points to a valid index in [_Themes.themeAsColors].
  void _ensureValidColorSelection() {
    if (!isIndexInRange(_Themes.themeAsColors, colorSelected)) {
      colorSelected = _defaultThemeIndex;
    }
  }

  /// Builds a [ThemeData] from brightness and custom money color roles.
  ThemeData _buildThemeData({
    required Brightness brightness,
    required MoneyThemeData moneyThemeData,
  }) {
    _ensureValidColorSelection();
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: _Themes.themeAsColors[colorSelected],
      brightness: brightness,
    );
    // Every surface that floats over the page gets the same border, so it stands out from what is behind it
    // in both brightnesses (a dark dialog over its dimmed backdrop is otherwise below 3:1).
    final BorderSide floatingBorder = BorderSide(color: colorScheme.primary, width: floatingSurfaceBorderWidth);
    final RoundedRectangleBorder floatingShape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(SizeForRadius.normal)),
      side: floatingBorder,
    );
    return ThemeData(
      colorScheme: colorScheme,
      cardTheme: const CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(SizeForRadius.normal))),
      ),
      dialogTheme: DialogThemeData(shape: floatingShape),
      popupMenuTheme: PopupMenuThemeData(shape: floatingShape),
      datePickerTheme: DatePickerThemeData(shape: floatingShape),
      bottomSheetTheme: BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(SizeForRadius.normal)),
          side: floatingBorder,
        ),
        clipBehavior: Clip.antiAlias,
      ),
      extensions: <ThemeExtension<dynamic>>[
        moneyThemeData,
      ],
    );
  }

  /// Returns localized display names for each available theme color.
  List<String> get themeColorNames => <String>[
    AppL10n.tr(AppTranslationKeys.themeColorPurple),
    AppL10n.tr(AppTranslationKeys.themeColorBlue),
    AppL10n.tr(AppTranslationKeys.themeColorTeal),
    AppL10n.tr(AppTranslationKeys.themeColorGreen),
    AppL10n.tr(AppTranslationKeys.themeColorYellow),
    AppL10n.tr(AppTranslationKeys.themeColorOrange),
    AppL10n.tr(AppTranslationKeys.themeColorPink),
  ];

  /// Builds popup menu items for selecting the current theme color.
  List<PopupMenuItem<int>> buildThemeColorMenuItems(BuildContext context) {
    return List<PopupMenuItem<int>>.generate(_Themes.themeAsColors.length, (int index) {
      final bool isSelected = index == colorSelected;
      final String themeColorName = themeColorNames[index];

      return PopupMenuItem<int>(
        value: index,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: SizeForPadding.medium),
          decoration: BoxDecoration(
            color: isSelected ? Theme.of(context).colorScheme.secondaryContainer : null,
            borderRadius: const BorderRadius.all(Radius.circular(SizeForRadius.small)),
          ),
          child: Row(
            key: Key('key_theme_$themeColorName'),
            children: <Widget>[
              Icon(
                isSelected ? Icons.color_lens : Icons.color_lens_outlined,
                color: _Themes.themeAsColors[index],
              ),
              const SizedBox(width: SizeForPadding.normal),
              Text(themeColorName),
            ],
          ),
        ),
      );
    });
  }

  /// Builds color-role values for [MoneyThemeData] based on [brightness].
  MoneyThemeData _buildMoneyThemeData(Brightness brightness) {
    final bool isDarkBrightness = brightness == Brightness.dark;
    Color pickByBrightness(Color dark, Color light) => isDarkBrightness ? dark : light;

    return MoneyThemeData(
      // These are read as text and must reach 4.5:1 on every surface, selected rows included: dark shades
      // are light, light shades dark (no amber or orange does in light, hence brown). test/accessibility checks each.
      success: pickByBrightness(Colors.green.shade300, Colors.green.shade900),
      warning: pickByBrightness(Colors.amber.shade300, Colors.brown.shade700),
      error: pickByBrightness(Colors.red.shade100, Colors.red.shade900),
      disabled: pickByBrightness(Colors.grey.shade400, Colors.grey.shade700),
      quantityPositive: pickByBrightness(Colors.blue.shade200, Colors.blue.shade900),
      quantityNegative: pickByBrightness(Colors.orange.shade300, Colors.brown.shade600),
      info: pickByBrightness(Colors.blue.shade200, Colors.blue.shade900),
    );
  }

  /// Builds and returns the dark theme data for the selected color seed.
  ThemeData get themeDataDark {
    return _buildThemeData(
      brightness: Brightness.dark,
      moneyThemeData: _buildMoneyThemeData(Brightness.dark),
    );
  }

  /// Builds and returns the light theme data for the selected color seed.
  ThemeData get themeDataLight {
    return _buildThemeData(
      brightness: Brightness.light,
      moneyThemeData: _buildMoneyThemeData(Brightness.light),
    );
  }

  /// Singleton accessor for the registered ThemeController instance.
  static ThemeController get to => instance ??= ThemeController();

  /// Toggles between light and dark theme modes and persists the change.
  void toggleThemeMode() {
    isDarkTheme = !isDarkTheme;
    primaryColor = themeData.colorScheme.primary;
    saveThemeToPreferences();
    updateTheme();
  }

  /// this will rebuild the app to use the current theme
  void updateTheme() {
    primaryColor = themeData.colorScheme.primary;
    notifyListeners();
  }

  /// Stores the latest responsive width classification for non-widget callers.
  void setDeviceWidthBreakpoints({
    required bool isSmall,
    required bool isMedium,
    required bool isLarge,
  }) {
    final bool hasChanged =
        isDeviceWidthSmall != isSmall || isDeviceWidthMedium != isMedium || isDeviceWidthLarge != isLarge;
    if (!hasChanged) {
      return;
    }
    isDeviceWidthSmall = isSmall;
    isDeviceWidthMedium = isMedium;
    isDeviceWidthLarge = isLarge;
    notifyListeners();
  }

  //--------------------------------------------------------
  // Color Helpers
}
