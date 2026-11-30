#!/usr/bin/env bash
# APK jobs do not need .NET, Haskell, Boost or Android emulator images.
# Never perform cleanup on developer machines or self-hosted runners.
set -euo pipefail
if [[ "${GITHUB_ACTIONS:-}" != 'true' || "${RUNNER_ENVIRONMENT:-}" != 'github-hosted' || "${RUNNER_OS:-}" != 'Linux' ]]; then
  echo 'Skipping Android disk cleanup outside a GitHub-hosted Linux runner.'
  exit 0
fi

echo 'Disk space before Android preparation:'
df -h .
for directory in /usr/share/dotnet /usr/local/.ghcup /opt/ghc /usr/local/share/boost; do
  if [[ -d "$directory" ]]; then
    sudo rm -rf -- "$directory"
  fi
done
# This job builds APKs without an emulator. Keep platform-tools, build-tools,
# platforms and every NDK intact; Gradle selects the Flutter-required version.
sdk_root="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/usr/local/lib/android/sdk}}"
# Only remove images from the standard GitHub-hosted SDK installation.
if [[ "$sdk_root" == '/usr/local/lib/android/sdk' && -d "$sdk_root/system-images" ]]; then
  sudo rm -rf -- "$sdk_root/system-images"
fi

echo 'Disk space available for NDK extraction and Gradle:'
df -h .
available_kb="$(df -Pk . | awk 'NR==2 {print $4}')"
minimum_kb=$((12 * 1024 * 1024))
if [[ ! "$available_kb" =~ ^[0-9]+$ ]] || (( available_kb < minimum_kb )); then
  echo '::error::Android build requires at least 12 GiB free before downloading/extracting the NDK. See disk usage above.'
  exit 1
fi
