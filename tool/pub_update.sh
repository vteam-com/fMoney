#!/bin/sh
# Gets and upgrades the packages, then lists the outdated ones. Shared by tool/check.sh and tool/clean.sh.
set -e

echo --------------- Pub Get
flutter pub get > /dev/null || { echo "Pub get failed"; exit 1; }

echo --------------- Pub Upgrade
flutter pub upgrade > /dev/null

echo --------------- Pub Outdated
flutter pub outdated
