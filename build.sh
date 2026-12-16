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
cyan -i "$IPA_INPUT" -o YTMusicPro.ipa -uwsf "$DEB_FILE" \
  -n "YTMusicPro" -b com.manuamarnath.ytmusicpro \
  -k Resources/app_icon.png --overwrite

echo "==> Done! Built $(pwd)/YTMusicPro.ipa"
