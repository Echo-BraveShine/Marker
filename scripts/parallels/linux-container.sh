#!/usr/bin/env bash
# Runs as guest root through Parallels; no sudo policy changes are needed.
set -euo pipefail
stage=$1
container=$2
checks=$3
mode=$4
lxc=/snap/bin/lxc
"$lxc" info "$container" >/dev/null
run="/root/marker-runs/$(basename "$stage")"
"$lxc" exec "$container" -- mkdir -p "$run"
"$lxc" --quiet file push "$stage/source.zip" "$container$run/source.zip"
"$lxc" --quiet file push "$stage/linux.sh" "$container$run/linux.sh"
"$lxc" exec "$container" -- bash "$run/linux.sh" "$run" '' "$checks" "$mode"
mkdir -p "$stage/output"
"$lxc" --quiet file pull -r "$container$run/output/" "$stage/"
"$lxc" exec "$container" -- rm -rf "$run"
