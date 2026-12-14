#!/bin/sh

# A clean start (flutter clean, pods, pub upgrade) recompiles everything and adds minutes: only on request.
if [ "$1" = "--clean" ]; then
	tool/clean.sh
fi

# Unit tests first: they take seconds, and a failure there stops before the long integration test.
flutter test --coverage --coverage-path=coverage/lcov_units.info || exit 1

flutter test integration_test --coverage --coverage-path=coverage/lcov_integration.info -d macos --enable-impeller || exit 1

# Flutter emits FNF:0/FNH:0 (line coverage only), which lcov 2.x treats as a
# fatal "empty" error; demote it so the merge can complete.
lcov --ignore-errors empty -a coverage/lcov_integration.info -a coverage/lcov_units.info -o coverage/lcov.info || exit 1

# Exclude generated localization files from coverage scoring.
if grep -q '^SF:lib/l10n/' coverage/lcov.info; then
	lcov --ignore-errors empty --remove coverage/lcov.info 'lib/l10n/*' -o coverage/lcov.info || exit 1
fi

if grep -q '^SF:.*/lib/l10n/' coverage/lcov.info; then
	lcov --ignore-errors empty --remove coverage/lcov.info '*/lib/l10n/*' -o coverage/lcov.info || exit 1
fi

genhtml --css-file coverage/genhtml.css -q coverage/lcov.info -o coverage/html > coverage/cc.txt

# keep the file cc.txt in git log, but also display it to the user
cat coverage/cc.txt

open coverage/html/index.html

# Coverage gate: the merged unit + integration line coverage must not drop below the minimum.
MIN_COVERAGE=95
awk -v min="$MIN_COVERAGE" '/^DA:/ { split($0, a, ","); total++; if (a[2] > 0) hit++ }
	END {
		rate = 100 * hit / total
		printf "Line coverage %.2f%% (minimum %d%%)\n", rate, min
		if (rate < min) { print "Coverage is below the minimum: add tests or remove dead code."; exit 1 }
	}' coverage/lcov.info || exit 1
