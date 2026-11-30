#!/usr/bin/env bash
# Run from any directory; credentials stay in the ignored fastlane/keys folder.
set -euo pipefail
project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$project_root"
export APP_STORE_CONNECT_API_KEY_PATH="${APP_STORE_CONNECT_API_KEY_PATH:-$project_root/fastlane/keys/app-store-connect.json}"
export MARKER_PRIVACY_URL="https://weibo.com/3564151515/4562240130518656"
export MARKER_SUPPORT_URL="https://weibo.com/3564151515"
export FASTLANE_SKIP_UPDATE_CHECK=1
export FASTLANE_OPT_OUT_USAGE=1
if [[ ! -f "$APP_STORE_CONNECT_API_KEY_PATH" ]]; then
  echo '未找到 API Key JSON，请放到 fastlane/keys/app-store-connect.json。' >&2
  exit 1
fi
if ! command -v bundle >/dev/null 2>&1; then
  echo '未找到 Bundler，请先安装 Ruby 和 Bundler。' >&2
  exit 1
fi
if ! bundle check >/dev/null 2>&1; then
  echo '正在安装项目锁定版本的 Fastlane…'
  bundle config set --local path vendor/bundle
  bundle install
fi
exec bundle exec fastlane upload_macos_metadata "$@"
