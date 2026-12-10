// Accessibility gate: lists the app's accessible-UI building blocks (inventory) and fails on the patterns
// that break accessibility or the one-implementation rule for dialogs, popups, buttons and empty states (rules). Contrast is checked by test/accessibility, which needs the real themes.
//
// Run from the project root (tool/check.sh does):
//   dart run tool/a11y_lint_helper.dart
//
// Silence one finding with a reason, on its line or the line above:
//   // ignore: a11y_theme_color - logos are drawn for a white background
import 'dart:io';

/// Folder of the app's sources.
const String _sourceFolder = 'lib';

/// Generated sources, never hand-written UI.
const List<String> _generatedFolders = <String>['lib/l10n/'];

/// Files that define the color palette itself, so they may name [Colors] directly.
const List<String> _paletteFiles = <String>[
  'lib/widgets/state/theme_controller.dart',
  'lib/widgets/pure/theme_custom_model.dart',
  'lib/helpers/color_helper.dart',
];

/// Exit code when a rule fails.
const int _failureExitCode = 1;

/// Floating surfaces get their shape and border from the theme, so each one stands out from what is behind it.
const List<String> _floatingSurfaceCalls = <String>[
  'Dialog',
  'AlertDialog',
  'SimpleDialog',
  'PopupMenuButton',
  'showMenu',
  'showModalBottomSheet',
];

/// Material dialogs whose frame differs from the app's: only [_dialogFrameFile] may build one (MyAlertDialog).
const List<String> _rawDialogCalls = <String>['Dialog', 'AlertDialog', 'SimpleDialog'];

/// The app's one dialog frame (MyAlertDialog): the theme's border, the app's layout, and Escape closes it.
const String _dialogFrameFile = 'lib/widgets/dialogs/dialog_widget.dart';

/// Material dropdowns: their menus have no border (they blend into a dark page), so MyDropdown replaces them.
const List<String> _rawDropdownCalls = <String>['DropdownButton', 'DropdownButtonFormField', 'DropdownMenu'];

/// Material icon buttons: only [_iconButtonFile] may build one (MyIconButton), so they all look and behave alike.
const List<String> _rawIconButtonCalls = <String>[
  'IconButton',
  'IconButton.filled',
  'IconButton.filledTonal',
  'IconButton.outlined',
];

/// The app's one icon button (MyIconButton).
const String _iconButtonFile = 'lib/widgets/pure/icon_button.dart';

/// Material action and link buttons: only [_buttonFile] may build one (MyButton), so actions look alike on every
/// screen.
const List<String> _rawButtonCalls = <String>[
  'ElevatedButton',
  'ElevatedButton.icon',
  'FilledButton',
  'FilledButton.icon',
  'FilledButton.tonal',
  'OutlinedButton',
  'OutlinedButton.icon',
  'TextButton',
  'TextButton.icon',
];

/// The app's one action button (MyButton).
const String _buttonFile = 'lib/widgets/pure/my_button_widget.dart';

/// A centered line of text saying an area is empty, which CenterMessage (the app's one empty state) replaces.
final RegExp _rawEmptyState = RegExp(r'^\s*child:\s*Text\(\s*AppL10n\.tr\(\s*AppTranslationKeys\.(no|empty)[A-Z]');

/// Icon-only buttons, which have no visible text for screen readers to announce.
const List<String> _iconButtonCalls = <String>[
  'IconButton',
  'IconButton.filled',
  'IconButton.filledTonal',
  'IconButton.outlined',
  'MyIconButton',
];

/// Images, which screen readers announce only through a label.
const List<String> _imageCalls = <String>[
  'Image.asset',
  'Image.network',
  'Image.memory',
  'Image.file',
  'SvgPicture.asset',
];

/// Widgets made tappable by hand, which have no built-in role or label.
const List<String> _handTappableCalls = <String>['GestureDetector', 'InkWell'];

/// One finding of a rule: where, which rule and why.
class A11yFinding {
  /// Creates a finding.
  const A11yFinding(this.path, this.line, this.rule, this.message);

  /// Source file.
  final String path;

  /// 1-based line of the offending code.
  final int line;

  /// Rule id, also the suffix of the ignore comment (`// ignore: a11y_<rule>`).
  final String rule;

  /// What to change.
  final String message;

  @override
  String toString() => '$path:$line  a11y_$rule  $message';
}

/// A call found in a source file: its 1-based line and the text between its parentheses.
class _Call {
  /// Creates a call.
  const _Call(this.line, this.arguments);

  /// 1-based line of the call.
  final int line;

  /// Source text between the call's parentheses.
  final String arguments;
}

/// Runs the gate on `lib/` and exits non-zero when a rule fails.
void main() {
  final List<File> files =
      Directory(_sourceFolder)
          .listSync(recursive: true)
          .whereType<File>()
          .where((File file) => file.path.endsWith('.dart'))
          .where((File file) => !_generatedFolders.any(file.path.startsWith))
          .toList()
        ..sort((File a, File b) => a.path.compareTo(b.path));

  final Map<String, int> inventory = <String, int>{};
  final List<A11yFinding> findings = <A11yFinding>[];
  for (final File file in files) {
    _checkFile(file.path, file.readAsStringSync(), inventory, findings);
  }

  stdout.writeln('    Accessibility inventory (lib/):');
  for (final MapEntry<String, int> entry in inventory.entries) {
    stdout.writeln('      ${entry.key.padRight(_inventoryLabelWidth)} ${entry.value}');
  }
  if (findings.isEmpty) {
    stdout.writeln('    No accessibility issues found.');
    return;
  }
  for (final A11yFinding finding in findings) {
    stdout.writeln('    $finding');
  }
  stdout.writeln('    ${findings.length} accessibility issue(s) found.');
  exitCode = _failureExitCode;
}

/// Width of the inventory labels, so the counts line up.
const int _inventoryLabelWidth = 48;

/// Counts the accessibility building blocks of one file into [inventory] and adds its rule failures to [findings].
void _checkFile(String path, String source, Map<String, int> inventory, List<A11yFinding> findings) {
  final List<String> lines = source.split('\n');

  void count(String label, int amount) => inventory[label] = (inventory[label] ?? 0) + amount;

  void report(String rule, int line, String message) {
    if (!_isIgnored(lines, line, rule)) {
      findings.add(A11yFinding(path, line, rule, message));
    }
  }

  for (final String name in _floatingSurfaceCalls) {
    final List<_Call> calls = _findCalls(source, name);
    count('floating surfaces (dialogs, menus, sheets)', calls.length);
    for (final _Call call in calls.where((_Call call) => _hasArgument(call, 'shape'))) {
      report('floating_surface_shape', call.line, '$name sets its own shape: the theme draws the standard border');
    }
  }

  if (path != _dialogFrameFile) {
    for (final String name in _rawDialogCalls) {
      for (final _Call call in _findCalls(source, name)) {
        report('dialog_frame', call.line, '$name has its own frame: use MyAlertDialog, the app\'s one dialog');
      }
    }
  }
  count('dropdowns (MyDropdown)', _uses(source, 'MyDropdown').length);
  for (final String name in _rawDropdownCalls) {
    for (final _Call call in _findCalls(source, name)) {
      report('dropdown', call.line, '$name draws a menu without a border: use MyDropdown');
    }
  }

  if (path != _iconButtonFile) {
    for (final String name in _rawIconButtonCalls) {
      for (final _Call call in _uses(source, name)) {
        report('icon_button', call.line, '$name looks unlike the app\'s other icon buttons: use MyIconButton');
      }
    }
  }

  if (path != _buttonFile) {
    for (final String name in _rawButtonCalls) {
      for (final _Call call in _uses(source, name)) {
        report('button', call.line, '$name looks unlike the app\'s other action buttons: use MyButton');
      }
    }
  }

  count('empty states (CenterMessage)', _uses(source, 'CenterMessage').length);
  for (final _Call call in _findCalls(
    source,
    'Center',
  ).where((_Call call) => _rawEmptyState.hasMatch(call.arguments))) {
    report('empty_state', call.line, 'Centered text for an empty area: use CenterMessage, the app\'s one empty state');
  }

  for (final String name in _iconButtonCalls) {
    final List<_Call> calls = _uses(source, name);
    count('icon buttons', calls.length);
    for (final _Call call in calls.where((_Call call) => !_hasArgument(call, 'tooltip'))) {
      report('icon_button_tooltip', call.line, '$name needs a tooltip: it is the label screen readers announce');
    }
  }

  for (final String name in _imageCalls) {
    final List<_Call> calls = _findCalls(source, name);
    count('images', calls.length);
    for (final _Call call in calls) {
      if (!_hasArgument(call, 'semanticLabel') && !_hasArgument(call, 'excludeFromSemantics')) {
        report('image_label', call.line, '$name needs a semanticLabel, or excludeFromSemantics when decorative');
      }
    }
  }

  for (final String name in _handTappableCalls) {
    count(
      'hand-made tappables (GestureDetector, InkWell)',
      _findCalls(source, name).where((_Call call) => _hasArgument(call, 'onTap')).length,
    );
  }
  count('Semantics widgets', _findCalls(source, 'Semantics').length);
  count('tooltips', _findCalls(source, 'Tooltip').length);
  count('8px text (SizeForText.nano)', RegExp(r'SizeForText\.nano\b').allMatches(source).length);

  if (!_paletteFiles.contains(path)) {
    for (final RegExpMatch match in RegExp(r'\bColors\.(\w+)').allMatches(source)) {
      if (match.group(1) != 'transparent') {
        report(
          'theme_color',
          _lineOf(source, match.start),
          '${match.group(0)} bypasses the theme, whose colors are contrast-checked: use a ColorScheme role',
        );
      }
    }
  }
}

/// Returns the calls of [name] in [source] that use it, leaving out its constructor declaration (`({`).
List<_Call> _uses(String source, String name) =>
    _findCalls(source, name).where((_Call call) => !call.arguments.trimLeft().startsWith('{')).toList();

/// Returns every call of [name] in [source] (constructor or function, generic or not), skipping longer names
/// that end with it and occurrences inside comments.
List<_Call> _findCalls(String source, String name) {
  final RegExp start = RegExp('(?<![\\w.])${RegExp.escape(name)}(?:<[^>(;]*>)?\\(');
  final List<_Call> calls = <_Call>[];
  for (final RegExpMatch match in start.allMatches(source)) {
    final int lineStart = source.lastIndexOf('\n', match.start) + 1;
    if (source.substring(lineStart, match.start).contains('//')) {
      continue;
    }
    final int end = _closingParenthesis(source, match.end);
    calls.add(_Call(_lineOf(source, match.start), source.substring(match.end, end)));
  }
  return calls;
}

/// Returns the index of the parenthesis that closes the one just before [from], skipping strings and comments.
int _closingParenthesis(String source, int from) {
  int depth = 1;
  int i = from;
  while (i < source.length) {
    final String char = source[i];
    if (char == '/' && source.startsWith('//', i)) {
      i = source.indexOf('\n', i);
      if (i < 0) {
        return source.length;
      }
    } else if (char == "'" || char == '"') {
      i = _endOfString(source, i);
    } else if (char == '(') {
      depth++;
    } else if (char == ')') {
      depth--;
      if (depth == 0) {
        return i;
      }
    }
    i++;
  }
  return source.length;
}

/// Returns the index of the quote that closes the string literal opening at [start].
int _endOfString(String source, int start) {
  final String quote = source[start];
  int i = start + 1;
  while (i < source.length && source[i] != quote) {
    i += source[i] == r'\' ? 2 : 1;
  }
  return i;
}

/// Whether [call] passes the named argument [name] at its own nesting level or below.
bool _hasArgument(_Call call, String name) => RegExp('(?<![\\w.])$name\\s*:').hasMatch(call.arguments);

/// Returns the 1-based line of [offset] in [source].
int _lineOf(String source, int offset) => '\n'.allMatches(source.substring(0, offset)).length + 1;

/// Whether [line] (1-based), or the line above it, carries `// ignore: a11y_<rule>` followed by a reason.
bool _isIgnored(List<String> lines, int line, String rule) {
  final RegExp ignore = RegExp('// ignore: a11y_$rule\\s*-\\s*\\S');
  final int index = line - 1;
  return ignore.hasMatch(lines[index]) || (index > 0 && ignore.hasMatch(lines[index - 1]));
}
