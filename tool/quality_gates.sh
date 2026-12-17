#!/bin/sh
# Checks shared by tool/check.sh and tool/release.sh: translations, analyzer, accessibility and tests.
# Only regenerates the localization files from the ARB files; it rewrites no source.
set -e

echo --------------- Generate Localization Keys
untranslated=$(flutter gen-l10n 2>&1 | grep "untranslated message" || true)
if [ -n "$untranslated" ]; then
  echo "$untranslated"
  echo "Missing translations: every key in lib/l10n/app_en.arb must exist in every app_*.arb"
  exit 1
fi
dart run tool/l10n_keys_generator_helper.dart > /dev/null

echo --------------- Analyze
flutter analyze lib test --no-pub

echo --------------- Accessibility
# Inventory and lint rules (tooltips, image labels, theme colors, floating-surface borders)
dart run tool/a11y_lint_helper.dart || { echo "Accessibility lint failed"; exit 1; }
# WCAG contrast of every theme the user can pick
flutter test test/accessibility --reporter=compact --no-pub > /dev/null || { echo "Accessibility contrast failed: run flutter test test/accessibility"; exit 1; }
echo "    Contrast: every theme meets WCAG 2 AA."

echo --------------- Test
echo "    Running tests..."
# test/accessibility already ran above
flutter test $(find test -name '*_test.dart' -not -path 'test/accessibility/*') --reporter=compact --no-pub
