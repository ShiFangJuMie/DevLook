#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

APP_NAME="DevLook"
SKIP_BUILD=0

for arg in "$@"; do
  case "$arg" in
    --skip-build)
      SKIP_BUILD=1
      ;;
    *)
      echo "error: unknown option '$arg' (supported: --skip-build)" >&2
      exit 2
      ;;
  esac
done

APP_BUNDLE="$ROOT_DIR/dist/${APP_NAME}.app"
if [[ "$SKIP_BUILD" != "1" || ! -d "$APP_BUNDLE" ]]; then
  ./scripts/build.sh --no-install
fi

VERSION="${VERSION:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_BUNDLE/Contents/Info.plist")}"
ARCHIVE_BASE="${APP_NAME}-${VERSION}-arm64"
DMG_PATH="$ROOT_DIR/dist/${ARCHIVE_BASE}.dmg"
ZIP_PATH="$ROOT_DIR/dist/${ARCHIVE_BASE}.zip"
CHECKSUM_PATH="$ROOT_DIR/dist/SHA256SUMS.txt"

STAGE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/${APP_NAME}-dmg.XXXXXX")"
trap 'rm -rf "$STAGE_DIR"' EXIT

echo "==> Staging ${APP_NAME}.app (${VERSION}, arm64)..."
ditto "$APP_BUNDLE" "$STAGE_DIR/${APP_NAME}.app"
ln -s /Applications "$STAGE_DIR/Applications"

rm -f "$DMG_PATH" "$ZIP_PATH" "$CHECKSUM_PATH"

echo "==> Creating DMG: $DMG_PATH"
hdiutil create \
  -volname "${APP_NAME} ${VERSION}" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "==> Creating ZIP: $ZIP_PATH"
ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$ZIP_PATH"

echo "==> Computing SHA-256 checksums..."
(
  cd "$ROOT_DIR/dist"
  shasum -a 256 "${ARCHIVE_BASE}.dmg" "${ARCHIVE_BASE}.zip" > "$CHECKSUM_PATH"
)

cat "$CHECKSUM_PATH"
echo "==> Release artifacts ready in $ROOT_DIR/dist/"
