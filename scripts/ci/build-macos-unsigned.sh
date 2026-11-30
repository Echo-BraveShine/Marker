#!/usr/bin/env bash
# Public CI packages are unsigned; App Store archives use the project's team.
set -euo pipefail
mode="${1:-release}"
case "$mode" in
  debug) configuration=Debug ;;
  release) configuration=Release ;;
  *) echo "Expected debug or release" >&2; exit 2 ;;
esac
flutter build macos "--$mode" --no-pub --config-only
xcodebuild -workspace macos/Runner.xcworkspace -scheme Runner \
  -configuration "$configuration" -derivedDataPath build/macos \
  CODE_SIGNING_ALLOWED=NO build
