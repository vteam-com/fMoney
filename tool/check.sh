#!/bin/sh
set -e

# shellcheck source=tool/fcheck.env
. "$(dirname "$0")/fcheck.env"

echo --------------- PreStep Generate App Version Data
"$(dirname "$0")/generate_version_data.sh"

echo --------------- Pub Get
flutter pub get > /dev/null || { echo "Pub get failed"; exit 1; }

echo --------------- Generate Localization Keys
untranslated=$(flutter gen-l10n 2>&1 | grep "untranslated message" || true)
if [ -n "$untranslated" ]; then
  echo "$untranslated"
  echo "Missing translations: every key in lib/l10n/app_en.arb must exist in every app_*.arb"
  exit 1
fi
dart run tool/l10n_keys_generator_helper.dart > /dev/null

echo --------------- Pub Upgrade
flutter pub upgrade > /dev/null

echo --------------- Pub Outdated
flutter pub outdated

echo --------------- Analyze
flutter analyze lib test --no-pub | sed 's/^/    /'

echo --------------- Accessibility
# Inventory and lint rules (tooltips, image labels, theme colors, floating-surface borders)
dart run tool/a11y_lint_helper.dart || { echo "Accessibility lint failed"; exit 1; }
# WCAG contrast of every theme the user can pick
flutter test test/accessibility --reporter=compact --no-pub > /dev/null || { echo "Accessibility contrast failed: run flutter test test/accessibility"; exit 1; }
echo "    Contrast: every theme meets WCAG 2 AA."

echo --------------- Test
echo "    Running tests..."
flutter test --reporter=compact --no-pub

echo --------------- fCheck
# Use an ephemeral private directory for this session's fcheck installation
# (avoid contaminating the user's global pub cache and avoid version conflicts)
mkdir -p "$PWD/$FCHECK_PUB_CACHE"
export PUB_CACHE="$PWD/$FCHECK_PUB_CACHE"

# Install the pinned version into the isolated cache, then run it.
# Note: `dart pub cache exec` doesn't exist on all Dart SDK versions; `pub global run` does.
dart pub global activate fcheck "$FCHECK_VERSION" > /dev/null
dart pub global run fcheck --svg --fix --strict

echo --------------- Format sources
dart format .
dart fix --apply
