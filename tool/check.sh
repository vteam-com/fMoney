#!/bin/sh
set -e

echo --------------- PreStep Generate App Version Data
"$(dirname "$0")/generate_version_data.sh"

"$(dirname "$0")/pub_update.sh"

"$(dirname "$0")/quality_gates.sh"

echo --------------- fCheck
"$(dirname "$0")/fcheck.sh" --svg --fix --strict

echo --------------- Format sources
dart format .
dart fix --apply
