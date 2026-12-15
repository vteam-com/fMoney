import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// WCAG 2 AA minimum for normal-size text (1.4.3).
const double _textMinimum = 4.5;

/// WCAG 2 AA minimum for the edges and states of UI components (1.4.11).
const double _uiMinimum = 3;

/// Number of seed colors the theme menu offers.
const int _themeColorCount = 7;

/// Minimum for separator hairlines: decorative, so outside WCAG, but they must stay visible on every surface.
const double _separatorMinimum = 1.5;

/// The modal barrier Flutter draws behind dialogs and bottom sheets.
const Color _modalBarrier = Colors.black54;

/// Checks every theme the user can pick (each seed color, light and dark) against WCAG 2 AA, and returns the
/// failures as readable lines, so one run lists the whole inventory.
List<String> _contrastFailures(ThemeData theme, String themeName) {
  final ColorScheme s = theme.colorScheme;
  final MoneyThemeData money = theme.extension<MoneyThemeData>()!;
  final List<String> failures = <String>[];

  void check(String what, Color foreground, Color background, double minimum) {
    final double ratio = contrastRatio(foreground, background);
    if (ratio < minimum) {
      failures.add('$themeName: $what is ${ratio.toStringAsFixed(2)}:1, needs $minimum:1');
    }
  }

  // Backgrounds that body text, amounts and statuses are drawn on: pages, cards, dialogs, selected rows.
  final Map<String, Color> textBackgrounds = <String, Color>{
    'surface': s.surface,
    'surfaceContainerLow': s.surfaceContainerLow,
    'surfaceContainer': s.surfaceContainer,
    'surfaceContainerHigh': s.surfaceContainerHigh,
    'surfaceContainerHighest': s.surfaceContainerHighest,
    'primaryContainer (selected row)': s.primaryContainer,
    'secondaryContainer': s.secondaryContainer,
  };
  final Map<String, Color> textColors = <String, Color>{
    'onSurface': s.onSurface,
    'onSurfaceVariant': s.onSurfaceVariant,
    'money.success': money.success,
    'money.warning': money.warning,
    'money.error': money.error,
    'money.disabled (zero amounts)': money.disabled,
    'money.quantityPositive': money.quantityPositive,
    'money.quantityNegative': money.quantityNegative,
    'money.info': money.info,
  };
  for (final MapEntry<String, Color> text in textColors.entries) {
    for (final MapEntry<String, Color> background in textBackgrounds.entries) {
      check('${text.key} text on ${background.key}', text.value, background.value, _textMinimum);
    }
  }
  // Separator hairlines (translucent) between rows, on every surface they are drawn on.
  for (final MapEntry<String, Color> background in textBackgrounds.entries) {
    final Color separator = Color.alphaBlend(theme.dividerTheme.color!, background.value);
    check('separator on ${background.key}', separator, background.value, _separatorMinimum);
  }
  // Text buttons and links are primary on pages, cards and dialogs.
  for (final String background in <String>['surface', 'surfaceContainerLow', 'surfaceContainerHigh']) {
    check('primary text on $background', s.primary, textBackgrounds[background]!, _textMinimum);
  }
  // Each Material "on" role on its own container.
  check('onPrimary on primary', s.onPrimary, s.primary, _textMinimum);
  check('onPrimaryContainer on primaryContainer', s.onPrimaryContainer, s.primaryContainer, _textMinimum);
  check('onSecondaryContainer on secondaryContainer', s.onSecondaryContainer, s.secondaryContainer, _textMinimum);
  check('onError on error', s.onError, s.error, _textMinimum);
  check('onErrorContainer on errorContainer', s.onErrorContainer, s.errorContainer, _textMinimum);
  // Tooltips: their text on their fill, and their border against the page behind them.
  final BoxDecoration tooltip = theme.tooltipTheme.decoration! as BoxDecoration;
  final Border tooltipBorder = tooltip.border! as Border;
  check('tooltip text on its fill', theme.tooltipTheme.textStyle!.color!, tooltip.color!, _textMinimum);
  for (final String page in <String>['surface', 'surfaceContainer']) {
    check('tooltip border against $page', tooltipBorder.top.color, textBackgrounds[page]!, _uiMinimum);
  }
  // An unchecked checkbox is only its outline, which must be seen on pages, cards and dialogs.
  final BorderSide checkboxOutline = WidgetStateProperty.resolveAs<BorderSide?>(
    theme.checkboxTheme.side,
    <WidgetState>{},
  )!;
  for (final String page in <String>['surface', 'surfaceContainer', 'surfaceContainerHigh']) {
    check('unchecked checkbox outline on $page', checkboxOutline.color, textBackgrounds[page]!, _uiMinimum);
  }

  // Floating surfaces must stand out from what is behind them (1.4.11): every one has the theme border, and
  // its edge (the border or, failing that, its fill) reaches 3:1 against the page or the dimmed page.
  final Color dimmedPage = Color.alphaBlend(_modalBarrier, s.surface);
  final List<(String, ShapeBorder?, Color, Color)> floating = <(String, ShapeBorder?, Color, Color)>[
    ('dialog', theme.dialogTheme.shape, s.surfaceContainerHigh, dimmedPage),
    ('popup menu', theme.popupMenuTheme.shape, s.surfaceContainer, s.surface),
    ('bottom sheet', theme.bottomSheetTheme.shape, s.surfaceContainerLow, dimmedPage),
  ];
  for (final (String name, ShapeBorder? shape, Color fill, Color behind) in floating) {
    final BorderSide side = shape is OutlinedBorder ? shape.side : BorderSide.none;
    if (side == BorderSide.none) {
      failures.add('$themeName: the $name theme has no border');
      continue;
    }
    check('$name border against its own fill', side.color, fill, _uiMinimum);
    final double edge = max(contrastRatio(side.color, behind), contrastRatio(fill, behind));
    if (edge < _uiMinimum) {
      failures.add('$themeName: $name edge against what is behind it is ${edge.toStringAsFixed(2)}:1, needs 3:1');
    }
  }
  return failures;
}

void main() {
  test('every theme meets WCAG 2 AA contrast for text, amounts and floating-surface borders', () {
    final List<String> failures = <String>[];
    for (int colorIndex = 0; colorIndex < _themeColorCount; colorIndex++) {
      final ThemeController controller = ThemeController()..colorSelected = colorIndex;
      failures
        ..addAll(_contrastFailures(controller.themeDataLight, 'theme $colorIndex light'))
        ..addAll(_contrastFailures(controller.themeDataDark, 'theme $colorIndex dark'));
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('the window shell is tinted with the chosen theme color', () {
    final Set<Color> shells = <Color>{
      for (int colorIndex = 0; colorIndex < _themeColorCount; colorIndex++)
        (ThemeController()..colorSelected = colorIndex).themeDataDark.colorScheme.surfaceContainer,
    };
    expect(shells, hasLength(_themeColorCount));
  });

  test('contrastColor picks the text color with the higher WCAG ratio', () {
    expect(contrastColor(Colors.white), Colors.black);
    expect(contrastColor(Colors.black), Colors.white);
    // Mid red: the old perceived-brightness rule picked white (4.0:1); black reads better (5.3:1).
    expect(contrastColor(Colors.red), Colors.black);
  });
}
