# AGENTS Notes

- Always document any new API you add (public or private). Every new function, method, class, and shared helper must include a concise doc comment at creation time.
- Avoid using "part" to break up files
- Always use dart type annotation, const and final
- Don’t assume. Don’t hide confusion. Surface tradeoffs.
- Minimum code that solves the problem. Nothing speculative.
- Touch only what you must. Clean up only your own mess.
- Define success criteria. Loop until verified.
- Before marking work complete, run `tool/check.sh`; it must pass cleanly with zero warnings, zero errors, and a perfect score of `100%`

## Code Coverage

- Merged line coverage (unit + macOS integration tests, as `tool/test.sh` reports it) must stay at or above 97%, a high-water mark; `tool/test.sh` fails below it. When coverage rises, raise `MIN_COVERAGE` in `tool/test.sh` (and this line) to the new whole percent; never lower it.
- New or changed code ships with tests that execute it. When you find uncovered code, either reach it with a test the way real usage would, or, if no real usage can reach it, remove it as dead code (keeping natural counterparts of used APIs, tested).
- Never exclude files from coverage or lower the minimum to pass the gate; generated localization files (`lib/l10n/`) are the only exclusion.

## Reuse Shared Widgets

- New UI code must first reuse an existing shared widget or helper (`lib/widgets/`, `lib/shared/presentation/`). If none fits, extend the shared one; create a new shared widget only as a last resort. No one-off copies.
- Never use a raw Flutter widget where a shared one exists, for example:
  - `MyIconButton` / `buildCopyButton` (not `IconButton`), `MyButton` (not `ElevatedButton`, `OutlinedButton`, `FilledButton`)
  - `MyAlertDialog` / `adaptiveScreenSizeDialog` / `runWithBusyDialog` (not `AlertDialog`, `Dialog`), `MyDropdown` (not `DropdownButton`)
  - `MyTextInput` (not `TextField`), `copyToClipboardAndInformUser` (not `Clipboard.setData`)
- `tool/a11y_lint_helper.dart` (run by `tool/check.sh`) fails on raw icon buttons, action buttons, dialogs and dropdowns; a deliberate exception needs `// ignore: a11y_<rule> - <reason>`.

## Adaptive Layout

- Every UX/UI/layout change must work on both large and narrow screens; design and check both, never only the one at hand.
- Decide from the room the widget actually gets (`LayoutBuilder` constraints), not the screen size, since panels and cards are narrower than the window; one parent decides and passes it down, so a header and its rows always agree.
- On narrow widths, give the primary content (names, amounts) the room: shrink fixed columns, fold secondary details into a subtitle, and turn captioned buttons into icon buttons whose tooltip is the caption.
- Columns that must line up (amounts, actions) keep fixed widths in both layouts.
- Buttons in a row stay balanced: every caption fits its button on one line and buttons side by side share one height. When a caption would wrap, stack the buttons full width (as `MyAlertDialog`'s compact alert does) or shorten the caption; never ship a lopsided pair of a one-line and a two-line button.
- Add a widget test at a narrow width alongside the wide one, asserting no overflow (`tester.takeException()` is null).

## Git

- Never run `git commit` or `git push`; the user reviews and commits changes themselves.
- After completing any code change, end the reply with a suggested commit message (short subject line, optional body with key points).
- Never add attribution lines (for example `Co-Authored-By:`) to suggested commit messages or PR descriptions.

## Localization Guardrails

- Never ship user-facing display text as inline string literals in widgets or view models.
- Treat these as user-facing and localize them:
  - `Text('...')`, `TextSpan(text: '...')`, `Tooltip(message: '...')`, `SnackBar(content: Text('...'))`
  - navigation labels/tooltips such as `MyNavigationItem(label: '...', tooltip: '...')`
  - dialog titles/buttons/messages, menu labels, empty-state strings, error/status strings.
- Use standard Flutter localization (`AppLocalizations`) through project helper (`AppL10n.tr(AppTranslationKeys.someKey)`), not raw `.tr` literals.
- `AppTranslationKeys` values must be stable key IDs (for example `'settings'`), never English display strings.
- `AppTranslationKeys` and the `app_l10n_resolver*_helper.dart` files are generated from the ARB: after `flutter gen-l10n`, run `dart run tool/l10n_keys_generator_helper.dart` (also run by `tool/check.sh`); never edit them by hand.
- Every new key must be added to every locale ARB (`tool/check.sh` fails otherwise):
  - `lib/l10n/app_en.arb`
  - `lib/l10n/app_fr.arb`
  - `lib/l10n/app_es.arb`
  - `lib/l10n/app_pt.arb`
- For parameterized strings, use placeholders in ARB and `AppL10n.tr(..., params: {...})`.
- After localization edits, always run:
  - `flutter gen-l10n`
  - `flutter analyze`
  - `fcheck --list full .`
- Before finishing, explicitly scan for probable missed display literals:
  - `rg -n "label:\\s*'|tooltip:\\s*'|Text\\('\\w|SnackBar\\(content:\\s*Text\\('|AppBar\\(title:\\s*Text\\('" lib`

## File Naming

- Use `snake_case` for *every* Dart file and include a suffix that reflects its primary role (`_view.dart`, `_screen.dart`, `_widget.dart`, `_panel.dart`, `_dialog.dart`, `_card.dart`, `_chart.dart`, `_service.dart`, `_controller.dart`, `_provider.dart`, `_repository.dart`, `_domain.dart`, `_model.dart`, `_helper.dart`, `_utils.dart`, `_state.dart`, `_data.dart`, `_test.dart`, etc.).
- Avoid generic filenames—constantly prefer `[feature]_[role].dart` (for example, `merge_payees_dialog.dart` instead of `merge_payees.dart`) so teammates see the intent without opening the file.
- When renaming to meet this convention, update all import/usage sites and rerun `flutter analyze` or `fcheck` to ensure the tree rebuilds cleanly.
