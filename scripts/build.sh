#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

CONFIGURATION="${CONFIGURATION:-Release}"
DERIVED_DATA="${DERIVED_DATA:-$ROOT_DIR/build/DerivedData}"
BUILT_APP="$DERIVED_DATA/Build/Products/$CONFIGURATION/DevLook.app"
INSTALL_DIR="${INSTALL_DIR:-/Applications}"
DEST_APP="$INSTALL_DIR/DevLook.app"
SKIP_INSTALL="${SKIP_INSTALL:-0}"
HOST_ARCH="$(uname -m)"

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Versions/Current/Frameworks/LaunchServices.framework/Versions/Current/Support/lsregister"

for arg in "$@"; do
  case "$arg" in
    --no-install)
      SKIP_INSTALL=1
      ;;
    --debug)
      CONFIGURATION="Debug"
      BUILT_APP="$DERIVED_DATA/Build/Products/$CONFIGURATION/DevLook.app"
      ;;
  esac
done

echo "==> Building DevLook ($CONFIGURATION)..."
xcodebuild \
  -project DevLook.xcodeproj \
  -scheme DevLook \
  -configuration "$CONFIGURATION" \
  -destination "platform=macOS,arch=$HOST_ARCH" \
  -derivedDataPath "$DERIVED_DATA" \
  build

if [[ "$SKIP_INSTALL" == "1" ]]; then
  echo "==> Build complete (skipped install): $BUILT_APP"
  exit 0
fi

echo "==> Installing DevLook.app to $DEST_APP..."
killall DevLook CodePreviewExtension MarkdownPreviewExtension 2>/dev/null || true
rm -rf "$DEST_APP"
ditto "$BUILT_APP" "$DEST_APP"

# Unregister DerivedData build paths from LaunchServices & PlugInKit so only /Applications/DevLook.app is active
for cfg in Release Debug; do
  CANDIDATE="$DERIVED_DATA/Build/Products/$cfg/DevLook.app"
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
