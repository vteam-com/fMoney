#!/bin/sh
set -e

echo --------------- PreStep Generate App Version Data
"$(dirname "$0")/generate_version_data.sh"

echo --------------- Pub Get
flutter pub get > /dev/null || { echo "Pub get failed"; exit 1; }

echo --------------- Pub Upgrade
flutter pub upgrade > /dev/null

echo --------------- Pub Outdated
flutter pub outdated

"$(dirname "$0")/quality_gates.sh"

echo --------------- fCheck
"$(dirname "$0")/fcheck.sh" --svg --fix --strict

echo --------------- Format sources
dart format .
dart fix --apply
