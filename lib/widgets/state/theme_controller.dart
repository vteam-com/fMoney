// ignore: fcheck_dead_code
// Dead code: setAppSizeTo* size the window for the integration tests; fcheck does not count test callers.
import 'package:cupertino_ui/cupertino_ui.dart';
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
  /// Available primary seed colors for the application theme: Apple's system palette.
  static final List<Color> themeAsColors = <Color>[
    CupertinoColors.systemPurple.color,
    CupertinoColors.systemBlue.color,
    CupertinoColors.systemTeal.color,
    CupertinoColors.systemGreen.color,
    CupertinoColors.systemYellow.color,
    CupertinoColors.systemOrange.color,
    CupertinoColors.systemPink.color,
  ];
}

/// Apple's neutral surface colors, one per Material surface role they fill.
class _AppleSurfaces {
  const _AppleSurfaces({
    required this.surface,
    required this.lowest,
    required this.low,
    required this.container,
    required this.high,
    required this.highest,
  });

  /// Fills surfaceContainer: the grouped page background.
  final Color container;

  /// Fills surfaceContainerHigh: dialogs and text field fills.
  final Color high;

  /// Fills surfaceContainerHighest: the most raised controls.
  final Color highest;

  /// Fills surfaceContainerLow.
  final Color low;

  /// Fills surfaceContainerLowest.
  final Color lowest;

  /// Fills surface: cards, bars and menus.
  final Color surface;
}

/// Apple's light-mode surfaces: systemBackground and the systemGray ramp.
const _AppleSurfaces _appleSurfacesLight = _AppleSurfaces(
  surface: Color(0xFFFFFFFF),
  lowest: Color(0xFFFFFFFF),
  low: Color(0xFFF9F9FB),
  container: Color(0xFFF2F2F7),
  high: Color(0xFFEBEBF0),
  highest: Color(0xFFE5E5EA),
);

/// Apple's dark-mode surfaces: systemBackground and the secondary and tertiary grouped backgrounds.
const _AppleSurfaces _appleSurfacesDark = _AppleSurfaces(
  surface: Color(0xFF1C1C1E),
  lowest: Color(0xFF000000),
  low: Color(0xFF1C1C1E),
  container: Color(0xFF242426),
  high: Color(0xFF2C2C2E),
  highest: Color(0xFF3A3A3C),
);

/// Opacity of the theme color mixed into the window's shell (surfaceContainer).
const double _shellTintAlpha = 0.08;

/// Width of a scrollbar's thumb: Apple's thin overlay scroller.
const double _scrollbarThickness = 6;

/// Corner radius of a scrollbar's thumb: half its thickness, for round ends.
const double _scrollbarRadius = 3;

/// Opacity of a scrollbar's thumb over the content it scrolls.
const double _scrollbarThumbAlpha = 0.5;

/// Width of the focus ring drawn around a focused text field.
const double _focusBorderWidth = 2;

/// Apple's secondary label color, opaque so it holds 4.5:1 on every surface above.
const Color _appleSecondaryLabelLight = Color(0xFF48484A);

/// Apple's secondary label color in dark mode, opaque.
const Color _appleSecondaryLabelDark = Color(0xFFC7C7CC);

/// Opacity of the label color in a separator hairline: enough to hold 1.5:1 on every surface, light and dark.
const double _separatorAlpha = 0.2;

/// Apple's control and card corner radius.
const double _appleRadius = 10;

const int _defaultThemeIndex = 0;
const double _fontScaleStep = 0.10;
const int _fontScalePercentFactor = 100;
const double _fontScalePercentDivisor = 100.0;
const int _fontScaleMinPercent = 40;
const int _fontScaleMaxPercent = 400;
const double _appWindowHeight = 900.0;

/// Width of the border the theme draws around every floating surface: dialogs, popup menus, date pickers, bottom sheets.
const double floatingSurfaceBorderWidth = 1;

/// Apple's alert and sheet corner radius, the theme's shape for every floating surface.
const double floatingSurfaceRadius = 14;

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

  /// The themes built for [_themesColor], by brightness; see [_themeFor].
  final Map<Brightness, ThemeData> _themes = <Brightness, ThemeData>{};

  /// The [colorSelected] the [_themes] were built for.
  int? _themesColor;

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

  /// Builds a [ThemeData] from brightness and custom money color roles, styled after Apple's Human Interface
  /// Guidelines: the system palette, neutral grouped surfaces, flat bars, hairline separators and Cupertino motion.
  ThemeData _buildThemeData({
    required Brightness brightness,
    required MoneyThemeData moneyThemeData,
  }) {
    _ensureValidColorSelection();
    final bool isDark = brightness == Brightness.dark;
    final _AppleSurfaces surfaces = isDark ? _appleSurfacesDark : _appleSurfacesLight;
    final ColorScheme seeded = ColorScheme.fromSeed(
      seedColor: _Themes.themeAsColors[colorSelected],
      brightness: brightness,
    );
    final ColorScheme colorScheme = seeded.copyWith(
      surface: surfaces.surface,
      surfaceContainerLowest: surfaces.lowest,
      surfaceContainerLow: surfaces.low,
      // The window's shell (toolbar, sidebar, view headers) is one color, tinted with the chosen theme color.
      surfaceContainer: Color.alphaBlend(seeded.primary.withValues(alpha: _shellTintAlpha), surfaces.container),
      surfaceContainerHigh: surfaces.high,
      surfaceContainerHighest: surfaces.highest,
      onSurface: isDark ? CupertinoColors.white : CupertinoColors.black,
      onSurfaceVariant: isDark ? _appleSecondaryLabelDark : _appleSecondaryLabelLight,
      surfaceTint: CupertinoColors.transparent,
    );
    // Every surface that floats over the page gets the same hairline border, so it stands out from what is
    // behind it in both brightnesses (a dark dialog over its dimmed backdrop is otherwise below 3:1).
    final BorderSide floatingBorder = BorderSide(color: colorScheme.outline, width: floatingSurfaceBorderWidth);
    final RoundedRectangleBorder floatingShape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(floatingSurfaceRadius)),
      side: floatingBorder,
    );
    const RoundedRectangleBorder controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(SizeForRadius.normal)),
    );
    const OutlineInputBorder noBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(SizeForRadius.normal)),
      borderSide: BorderSide.none,
    );
    const PageTransitionsTheme cupertinoTransitions = PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      },
    );
    // The window's shell, around the content: toolbars and navigation bars. Liquid Glass gives bars no backdrop of
    // their own, so they take the page's color and their controls float on glass (see LiquidGlass).
    final Color shell = colorScheme.surfaceContainer;
    return ThemeData(
      colorScheme: colorScheme,
      // Apple's San Francisco type ramp (falls back to the platform font where SF is absent).
      typography: Typography.material2021(platform: TargetPlatform.iOS),
      scaffoldBackgroundColor: colorScheme.surfaceContainer,
      canvasColor: colorScheme.surface,
      splashFactory: NoSplash.splashFactory,
      pageTransitionsTheme: cupertinoTransitions,
      cupertinoOverrideTheme: NoDefaultCupertinoThemeData(
        brightness: brightness,
        primaryColor: colorScheme.primary,
        scaffoldBackgroundColor: colorScheme.surfaceContainer,
        barBackgroundColor: shell,
        // Apple tints switches with the app's accent color (green is only the system default).
        applyThemeToAll: true,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: shell,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(_appleRadius))),
      ),
      // Apple's separator: the label color, translucent, so a hairline shows on every surface in both brightnesses.
      dividerTheme: DividerThemeData(
        color: colorScheme.onSurface.withValues(alpha: _separatorAlpha),
        thickness: 0,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colorScheme.surfaceContainerHigh,
        border: noBorder,
        enabledBorder: noBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(SizeForRadius.normal)),
          borderSide: BorderSide(color: colorScheme.primary, width: _focusBorderWidth),
        ),
      ),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(shape: WidgetStatePropertyAll<OutlinedBorder>(controlShape)),
      ),
      outlinedButtonTheme: const OutlinedButtonThemeData(
        style: ButtonStyle(shape: WidgetStatePropertyAll<OutlinedBorder>(controlShape)),
      ),
      textButtonTheme: const TextButtonThemeData(
        style: ButtonStyle(shape: WidgetStatePropertyAll<OutlinedBorder>(controlShape)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(_appleRadius))),
      ),
      dialogTheme: DialogThemeData(
        shape: floatingShape,
        elevation: 0,
        backgroundColor: colorScheme.surfaceContainerHigh,
      ),
      // A macOS help tag: a light floating panel with the theme's hairline border, not Material's dark slab.
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          border: Border.fromBorderSide(floatingBorder),
          borderRadius: const BorderRadius.all(Radius.circular(SizeForRadius.small)),
        ),
        textStyle: TextStyle(color: colorScheme.onSurface, fontSize: SizeForText.small),
      ),
      // Apple's checkbox: a small rounded square, outlined when off and filled with the accent color when on.
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(SizeForRadius.small))),
        side: WidgetStateBorderSide.resolveWith(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? const BorderSide(color: CupertinoColors.transparent)
              : BorderSide(color: colorScheme.outline),
        ),
        fillColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => states.contains(WidgetState.selected) ? colorScheme.primary : null,
        ),
        checkColor: WidgetStatePropertyAll<Color>(colorScheme.onPrimary),
        overlayColor: const WidgetStatePropertyAll<Color>(CupertinoColors.transparent),
        splashRadius: 0,
      ),
      // Apple's tokens: tinted capsules with no outline.
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: colorScheme.secondaryContainer,
        labelStyle: TextStyle(color: colorScheme.onSecondaryContainer),
      ),
      // A disclosure row: no lines appear above and below it when it opens.
      expansionTileTheme: const ExpansionTileThemeData(shape: Border(), collapsedShape: Border()),
      // Apple's overlay scroller: a thin rounded thumb and no track.
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll<double>(_scrollbarThickness),
        radius: const Radius.circular(_scrollbarRadius),
        thumbColor: WidgetStatePropertyAll<Color>(colorScheme.onSurfaceVariant.withValues(alpha: _scrollbarThumbAlpha)),
        trackVisibility: const WidgetStatePropertyAll<bool>(false),
      ),
      popupMenuTheme: PopupMenuThemeData(shape: floatingShape, elevation: 0, color: colorScheme.surfaceContainer),
      datePickerTheme: DatePickerThemeData(shape: floatingShape, elevation: 0),
      bottomSheetTheme: BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(floatingSurfaceRadius)),
          side: floatingBorder,
        ),
        elevation: 0,
        clipBehavior: Clip.antiAlias,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll<Color>(CupertinoColors.white),
        trackOutlineColor: const WidgetStatePropertyAll<Color>(CupertinoColors.transparent),
        trackColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? CupertinoColors.systemGreen.color
              : colorScheme.surfaceContainerHighest,
        ),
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

  /// The seed colors the user can pick from, in the same order as [themeColorNames].
  List<Color> get themeColors => _Themes.themeAsColors;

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

  /// Returns the dark theme data for the selected color seed.
  ThemeData get themeDataDark => _themeFor(Brightness.dark);

  /// Returns the light theme data for the selected color seed.
  ThemeData get themeDataLight => _themeFor(Brightness.light);

  /// Returns the theme of [brightness] for the selected color seed, built once per seed.
  ///
  /// A theme built again is equal in content but not `==` (its extensions have no equality), and [MaterialApp]
  /// animates from the old theme to such a new one for 200 ms, rebuilding every widget that reads the theme on each
  /// frame: the app rebuilt its themes on every preference change and window resize frame, and stuttered.
  ThemeData _themeFor(Brightness brightness) {
    _ensureValidColorSelection();
    if (_themesColor != colorSelected) {
      _themes.clear();
      _themesColor = colorSelected;
    }
    return _themes[brightness] ??= _buildThemeData(
      brightness: brightness,
      moneyThemeData: _buildMoneyThemeData(brightness),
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
