#!/bin/sh
# Prints the value of the top-level field $1 (such as name or version) of pubspec.yaml, without quotes.
# Shared by tool/generate_version_data.sh and tool/release.sh, so both read the version the same way.
set -e

cd "$(dirname "$0")/.."
awk -F': *' -v field="$1" '$1 == field {print $2; exit}' pubspec.yaml | tr -d '"' | xargs
