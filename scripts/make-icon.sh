#!/bin/bash
# 由 make-icon.swift 生成 Resources/App/AppIcon.icns 和 docs/icon.png
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
swift scripts/make-icon.swift "$TMP/icon_1024.png" >/dev/null
SET="$TMP/AppIcon.iconset"; mkdir "$SET"
for s in 16 32 128 256 512; do
  sips -z $s $s "$TMP/icon_1024.png" --out "$SET/icon_${s}x${s}.png" >/dev/null
  d=$((s*2)); sips -z $d $d "$TMP/icon_1024.png" --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o Resources/App/AppIcon.icns
mkdir -p docs; sips -z 256 256 "$TMP/icon_1024.png" --out docs/icon.png >/dev/null
echo "✓ Resources/App/AppIcon.icns, docs/icon.png"
