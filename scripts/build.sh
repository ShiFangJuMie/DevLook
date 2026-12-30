#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

CONFIGURATION="${CONFIGURATION:-Release}"
INSTALL_DIR="${INSTALL_DIR:-/Applications}"
DEST_APP="$INSTALL_DIR/DevLook.app"
SKIP_INSTALL="${SKIP_INSTALL:-0}"
UNIVERSAL="${UNIVERSAL:-0}"
HOST_ARCH="$(uname -m)"
DESTINATION="platform=macOS,arch=$HOST_ARCH"

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Versions/Current/Frameworks/LaunchServices.framework/Versions/Current/Support/lsregister"

for arg in "$@"; do
  case "$arg" in
    --no-install)
      SKIP_INSTALL=1
      ;;
    --universal)
      UNIVERSAL=1
      DESTINATION="generic/platform=macOS"
      ;;
    --debug)
      CONFIGURATION="Debug"
      ;;
  esac
done

ONLY_ACTIVE_SETTING="YES"
if [[ "$UNIVERSAL" == "1" ]]; then
  ONLY_ACTIVE_SETTING="NO"
fi

echo "==> Building DevLook ($CONFIGURATION, ONLY_ACTIVE_ARCH=$ONLY_ACTIVE_SETTING)..."
xcodebuild \
  -project DevLook.xcodeproj \
  -scheme DevLook \
  -configuration "$CONFIGURATION" \
  -destination "$DESTINATION" \
  ONLY_ACTIVE_ARCH="$ONLY_ACTIVE_SETTING" \
  build

TARGET_BUILD_DIR="$(
  xcodebuild \
    -project DevLook.xcodeproj \
    -scheme DevLook \
    -configuration "$CONFIGURATION" \
    -destination "$DESTINATION" \
    ONLY_ACTIVE_ARCH="$ONLY_ACTIVE_SETTING" \
    -showBuildSettings 2>/dev/null \
  | awk -F' = ' '/ TARGET_BUILD_DIR / {print $2; exit}'
)"

BUILT_APP="$TARGET_BUILD_DIR/DevLook.app"
if [[ ! -d "$BUILT_APP" ]]; then
  echo "error: Expected built app at $BUILT_APP" >&2
  exit 1
fi

if [[ "$SKIP_INSTALL" == "1" ]]; then
  echo "==> Build complete (skipped install): $BUILT_APP"
  exit 0
fi

echo "==> Installing DevLook.app to $DEST_APP..."
killall DevLook CodePreviewExtension MarkdownPreviewExtension 2>/dev/null || true
rm -rf "$DEST_APP"
ditto "$BUILT_APP" "$DEST_APP"

# Unregister intermediate DerivedData build paths so PlugInKit only tracks /Applications/DevLook.app
PRODUCTS_ROOT="$(dirname "$TARGET_BUILD_DIR")"
for cfg in Release Debug; do
  CANDIDATE="$PRODUCTS_ROOT/$cfg/DevLook.app"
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
