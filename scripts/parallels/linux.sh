#!/usr/bin/env bash
set -euo pipefail
export PATH="/snap/bin:$PATH"
stage=$1
flutter=${2:-}
if [ -z "$flutter" ]; then
  flutter=/opt/marker-ci/flutter/bin/flutter
  [ -x "$flutter" ] || flutter="$HOME/.local/share/marker/flutter/bin/flutter"
fi
mode=${4:-store}
fail() { echo "Error: $*" >&2; exit 1; }
for tool in python3 git tar cmake ninja clang pkg-config; do
  command -v "$tool" >/dev/null || fail "Missing $tool. Run scripts/parallels/setup-ubuntu.sh inside Ubuntu first."
done
[ -r "$stage/source.zip" ] || fail "Cannot read shared source.zip: $stage. Check Parallels Tools and folder sharing."
[ -x "$flutter" ] || fail "Flutter not found: $flutter. Run setup-ubuntu.sh or specify --flutter."
if [ "$mode" != portable ]; then
  . /etc/os-release
  [ "$ID" = ubuntu ] && [ "$VERSION_ID" = 24.04 ] || fail 'Store Snap packaging requires Ubuntu 24.04 (core24).'
  command -v snapcraft >/dev/null || fail 'Missing Snapcraft. Run setup-ubuntu.sh first.'
  sudo -n true || fail 'Snapcraft requires sudo. Run sudo -v in the Ubuntu session before building; no sudo policy is changed by this script.'
fi
pkg-config --exists gtk+-3.0 webkit2gtk-4.1 fontconfig libsecret-1 jsoncpp libcurl || fail 'Missing native development dependencies. Run setup-ubuntu.sh first.'
export CI=true FLUTTER_SUPPRESS_ANALYTICS=true
export PATH="$(dirname "$flutter"):$PATH"
work=$(mktemp -d "${TMPDIR:-/tmp}/marker-build.XXXXXXXX")
trap 'echo "Guest working directory: $work"' EXIT
python3 - "$stage/source.zip" "$work" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1]) as archive:
    archive.extractall(sys.argv[2])
PY
cd "$work"
"$flutter" --version --machine > sdk.json
python3 - <<'PY'
import json
from pathlib import Path
raw = Path('sdk.json').read_text()
assert json.loads(raw[raw.index('{'):])['frameworkVersion'] == json.loads(Path('.fvmrc').read_text())['flutter'], 'Flutter version mismatch'
PY
"$flutter" pub get --enforce-lockfile
python3 scripts/check_linux_renderer_dependencies.py --project-dir .
if [ "$3" = 1 ]; then
  "$flutter" analyze --no-pub
  "$flutter" test --no-pub --concurrency=1
fi
"$flutter" build linux --release --no-pub
case "$(uname -m)" in aarch64) arch=arm64 ;; x86_64) arch=x64 ;; *) echo 'Unsupported ABI'; exit 1 ;; esac
bundle="build/linux/$arch/release/bundle"
test -s "$bundle/marker"
test -s "$bundle/data/icudtl.dat"
test -s "$bundle/lib/libflutter_linux_gtk.so"
mkdir -p "$stage/output"
if [ "$mode" = portable ]; then
  tar -czf "$stage/output/Marker-linux-$arch.tar.gz.partial" -C "$bundle" .
  mv "$stage/output/Marker-linux-$arch.tar.gz.partial" "$stage/output/Marker-linux-$arch.tar.gz"
else
  python3 scripts/prepare_snap.py --architecture "$arch"
  sudo -n snapcraft pack --destructive-mode
  shopt -s nullglob
  packages=(marker-document_*.snap)
  [ "${#packages[@]}" -eq 1 ] || { echo 'Expected exactly one Store Snap'; exit 1; }
  test -s "${packages[0]}"
  unsquashfs -s "${packages[0]}"
  cp -- "${packages[0]}" "$stage/output/"
  cp snap/snapcraft.yaml "$stage/output/snapcraft.yaml"
fi
rm -rf -- "$work"
