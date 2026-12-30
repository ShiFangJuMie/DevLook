#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

APP_NAME="DevLook"
CONFIGURATION="${CONFIGURATION:-Release}"
INSTALL_DIR="${INSTALL_DIR:-/Applications}"
DEST_APP="$INSTALL_DIR/${APP_NAME}.app"
SKIP_INSTALL="${SKIP_INSTALL:-0}"
DESTINATION="platform=macOS,arch=arm64"

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Versions/Current/Frameworks/LaunchServices.framework/Versions/Current/Support/lsregister"

for arg in "$@"; do
  case "$arg" in
    --no-install)
      SKIP_INSTALL=1
      ;;
    --debug)
      CONFIGURATION="Debug"
      ;;
    *)
      echo "error: unknown option '$arg' (supported: --no-install, --debug)" >&2
      exit 2
      ;;
  esac
done

echo "==> Building ${APP_NAME} ($CONFIGURATION, arm64)..."
xcodebuild \
  -project "${APP_NAME}.xcodeproj" \
  -scheme "${APP_NAME}" \
  -configuration "$CONFIGURATION" \
  -destination "$DESTINATION" \
  ARCHS=arm64 \
  ONLY_ACTIVE_ARCH=YES \
  build

TARGET_BUILD_DIR="$(
  xcodebuild \
    -project "${APP_NAME}.xcodeproj" \
    -scheme "${APP_NAME}" \
    -configuration "$CONFIGURATION" \
    -destination "$DESTINATION" \
    ARCHS=arm64 \
    ONLY_ACTIVE_ARCH=YES \
    -showBuildSettings 2>/dev/null \
  | awk -F' = ' '/ TARGET_BUILD_DIR / {print $2; exit}'
)"

BUILT_APP="$TARGET_BUILD_DIR/${APP_NAME}.app"
if [[ ! -d "$BUILT_APP" ]]; then
  echo "error: expected built app at $BUILT_APP" >&2
  exit 1
fi

if [[ "$SKIP_INSTALL" == "1" ]]; then
  mkdir -p "$ROOT_DIR/dist"
  rm -rf "$ROOT_DIR/dist/${APP_NAME}.app"
  ditto "$BUILT_APP" "$ROOT_DIR/dist/${APP_NAME}.app"
  echo "==> Built (no-install): $ROOT_DIR/dist/${APP_NAME}.app"
  exit 0
fi

echo "==> Atomically deploying ${APP_NAME}.app to $DEST_APP..."
killall DevLook CodePreviewExtension MarkdownPreviewExtension 2>/dev/null || true

STAGE_APP="${INSTALL_DIR}/.${APP_NAME}.app.staging.$$"
OLD_APP="${INSTALL_DIR}/.${APP_NAME}.app.old.$$"
ditto "$BUILT_APP" "$STAGE_APP"
if [[ -d "$DEST_APP" ]]; then
  mv "$DEST_APP" "$OLD_APP"
fi
mv "$STAGE_APP" "$DEST_APP"
rm -rf "$OLD_APP"

# Unregister intermediate DerivedData build paths so PlugInKit only tracks /Applications/DevLook.app
PRODUCTS_ROOT="$(dirname "$TARGET_BUILD_DIR")"
for cfg in Release Debug; do
  CANDIDATE="$PRODUCTS_ROOT/$cfg/${APP_NAME}.app"
  "$LSREGISTER" -u "$CANDIDATE" 2>/dev/null || true
  pluginkit -r "$CANDIDATE/Contents/PlugIns/CodePreviewExtension.appex" 2>/dev/null || true
  pluginkit -r "$CANDIDATE/Contents/PlugIns/MarkdownPreviewExtension.appex" 2>/dev/null || true
done

"$LSREGISTER" -f -R -trusted "$DEST_APP"
pluginkit -a "$DEST_APP/Contents/PlugIns/CodePreviewExtension.appex"
pluginkit -a "$DEST_APP/Contents/PlugIns/MarkdownPreviewExtension.appex"
pluginkit -e use -i com.devlook.app.CodePreviewExtension
pluginkit -e use -i com.devlook.app.MarkdownPreviewExtension
qlmanage -r

echo "==> Installed $DEST_APP and activated Quick Look extensions."
