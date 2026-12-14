#!/usr/bin/env bash
# Run inside the dedicated Ubuntu build VM, from a project checkout or share.
set -euo pipefail
export PATH="/snap/bin:$PATH"
. /etc/os-release
if [[ "$ID" != ubuntu || "$VERSION_ID" != 24.04 ]]; then
  echo 'Ubuntu 24.04 is required for the core24 Store package. Use a 24.04 VM.' >&2
  exit 1
fi
root=$(cd "$(dirname "$0")/../.." && pwd)
sdk=${MARKER_FLUTTER_HOME:-"$HOME/.local/share/marker/flutter"}
sudo apt-get update
sudo apt-get install -y git curl unzip xz-utils zip python3 clang cmake ninja-build \
  pkg-config libgtk-3-dev libfontconfig1-dev libwebkit2gtk-4.1-dev \
  libsecret-1-dev libjsoncpp-dev libcurl4-openssl-dev libgl1 libgl1-mesa-dri squashfs-tools
if ! command -v snapcraft >/dev/null; then
  sudo snap install snapcraft --classic
fi
version=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["flutter"])' "$root/.fvmrc")
if [[ ! -e "$sdk" ]]; then
  mkdir -p "$(dirname "$sdk")"
  git clone --depth 1 --branch "$version" https://github.com/flutter/flutter.git "$sdk"
fi
"$sdk/bin/flutter" --version
python3 - "$sdk/bin/cache/flutter.version.json" "$version" <<'PY'
import json, sys
assert json.load(open(sys.argv[1]))['frameworkVersion'] == sys.argv[2], 'Flutter version mismatch; choose a separate MARKER_FLUTTER_HOME'
PY
"$sdk/bin/flutter" config --enable-linux-desktop
"$sdk/bin/flutter" precache --linux
printf '\nUbuntu build environment ready. Pass --flutter %q from the Mac build command.\n' "$sdk/bin/flutter"
