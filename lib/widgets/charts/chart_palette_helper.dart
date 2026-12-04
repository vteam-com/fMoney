import 'dart:ui';

/// Categorical colors for a light background, in the fixed order they are given out.
const List<Color> _lightSeries = <Color>[
  Color(0xFF257DE0), // blue
  Color(0xFFF47230), // orange
  Color(0xFF00B894), // aqua
  Color(0xFFF2A600), // yellow
  Color(0xFFEE7FAC), // magenta
  Color(0xFF008A17), // green
  Color(0xFF6A4CE2), // violet
  Color(0xFFEC4647), // red
];

/// Categorical colors for a dark background: the same hues, stepped for the dark surface.
const List<Color> _darkSeries = <Color>[
  Color(0xFF338CED),
  Color(0xFFE76624),
  Color(0xFF00A888),
  Color(0xFFD28E05),
  Color(0xFFE24D8B),
  Color(0xFF0AAC23),
  Color(0xFF9887EF),
  Color(0xFFEB6263),
];

const Color _lightOther = Color(0xFFB0B0B0);
const Color _darkOther = Color(0xFF6B6B6B);

/// Color of the series at [index] (0 to 7) in the categorical palette; series past the eighth must be folded into
/// "Other" by the caller, since a ninth hue would no longer be told apart.
Color chartSeriesColor(int index, {required bool darkTheme}) => (darkTheme ? _darkSeries : _lightSeries)[index];

/// Neutral color of the "Other" series that groups the smallest ones.
Color chartOtherColor({required bool darkTheme}) => darkTheme ? _darkOther : _lightOther;
