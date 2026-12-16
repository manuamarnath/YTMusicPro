#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

IPA_INPUT="${1:-$(ls -t decrypted-ipa/*.ipa 2>/dev/null | head -n 1 || true)}"
if [[ -z "$IPA_INPUT" || ! -f "$IPA_INPUT" ]]; then
  echo "Error: No decrypted .ipa found in decrypted-ipa/ (or pass path as first argument)."
  exit 1
fi

export THEOS="${THEOS:-$HOME/theos}"
export PATH="/opt/homebrew/opt/make/libexec/gnubin:$HOME/.local/bin:$PATH"

echo "==> Building YTMusicPro tweak..."
make clean package DEBUG=0 FINALPACKAGE=1 SIDELOADING=1

DEB_FILE=$(ls -t packages/*.deb | head -n 1)
echo "==> Injecting $DEB_FILE into $IPA_INPUT..."
cyan -i "$IPA_INPUT" -o YTMusicPro.ipa -uwesf "$DEB_FILE" \
  -n "YTMusicPro" -b com.manuamarnath.ytmusicpro \
  -k Resources/app_icon.png --overwrite

echo "==> Replacing Launch Screen logo with YTMusicPro splash..."
TMP_DIR=$(mktemp -d)
unzip -q YTMusicPro.ipa -d "$TMP_DIR"
APP_DIR=$(find "$TMP_DIR/Payload" -maxdepth 1 -name "*.app" | head -n 1)
if [[ -n "$APP_DIR" ]]; then
  rm -rf "$APP_DIR/Launch.storyboardc"
  sips -z 120 120 Resources/app_icon.png --out "$APP_DIR/YTMProLaunchIcon.png" >/dev/null
  sips -z 240 240 Resources/app_icon.png --out "$APP_DIR/YTMProLaunchIcon@2x.png" >/dev/null
  sips -z 360 360 Resources/app_icon.png --out "$APP_DIR/YTMProLaunchIcon@3x.png" >/dev/null
  /usr/libexec/PlistBuddy -c "Delete :UILaunchStoryboardName" "$APP_DIR/Info.plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Delete :UILaunchScreen" "$APP_DIR/Info.plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Add :UILaunchScreen dict" "$APP_DIR/Info.plist"
  /usr/libexec/PlistBuddy -c "Add :UILaunchScreen:UIImageName string YTMProLaunchIcon" "$APP_DIR/Info.plist"
  (cd "$TMP_DIR" && zip -qr "$OLDPWD/YTMusicPro.ipa" Payload)
fi
rm -rf "$TMP_DIR"

echo "==> Done! Built $(pwd)/YTMusicPro.ipa"
