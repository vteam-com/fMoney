#!/bin/sh
# Installs the pinned fCheck into the project's private pub cache and runs it with the given flags.
# Used by tool/check.sh and tool/release.sh, so both run the same version the same way.
set -e

# shellcheck source=tool/fcheck.env
. "$(dirname "$0")/fcheck.env"

# Use a private directory for fcheck's installation
# (avoid contaminating the user's global pub cache and avoid version conflicts)
mkdir -p "$PWD/$FCHECK_PUB_CACHE"
export PUB_CACHE="$PWD/$FCHECK_PUB_CACHE"

# Note: `dart pub cache exec` doesn't exist on all Dart SDK versions; `pub global run` does.
dart pub global activate fcheck "$FCHECK_VERSION" > /dev/null
dart pub global run fcheck "$@"
