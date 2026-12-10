#!/bin/bash
# FinderHere 构建脚本（swiftc + codesign，无需 Xcode 工程）
#
#   ./build.sh            构建 build/FinderHere.app（arm64 + x86_64）
#   ./build.sh install    构建并安装到 ~/Applications，注册启用访达扩展
#   ./build.sh dist       构建并打包 build/dist/FinderHere-<版本>.zip / .dmg
#   ./build.sh icon       由 AppIcon.icon 导出 README 预览图 docs/icon.png
#
# 环境变量：
#   SIGN_IDENTITY   签名身份，默认 "-"（ad-hoc）；可设为 "Developer ID Application: …"
#   VERSION         覆盖版本号，默认读取 VERSION 文件
set -euo pipefail
cd "$(dirname "$0")"

# 优先使用 Xcode 工具链（Command Line Tools 缺少 SwiftUI 宏插件）
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

APP_ID=top.boybook.finderhere
EXT_ID=$APP_ID.FinderExtension
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
VERSION="${VERSION:-$(tr -d '[:space:]' < VERSION)}"
VERSION="${VERSION#v}"
BUILD_NUMBER="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
MIN_OS=13.0
SDK="$(xcrun --sdk macosx --show-sdk-path)"
ARCHS=(arm64 x86_64)

OUT=build
APP="$OUT/FinderHere.app"
APPEX="$APP/Contents/PlugIns/FinderHereExtension.appex"

compile() { # module output sources...（额外参数通过 EXTRA 传入）
  local module=$1 output=$2; shift 2
  local slices=()
  for arch in "${ARCHS[@]}"; do
    xcrun swiftc -O -swift-version 5 -sdk "$SDK" \
      -target "$arch-apple-macos$MIN_OS" -module-name "$module" \
      ${EXTRA[@]+"${EXTRA[@]}"} -o "$OUT/obj/$module-$arch" "$@"
    slices+=("$OUT/obj/$module-$arch")
  done
  lipo -create "${slices[@]}" -output "$output"
}

bundle_resources() { # src-dir bundle-contents-dir
  local src=$1 contents=$2
  mkdir -p "$contents/Resources"
  cp "$src/Info.plist" "$contents/Info.plist"
  /usr/libexec/PlistBuddy \
    -c "Set :CFBundleShortVersionString $VERSION" \
    -c "Set :CFBundleVersion $BUILD_NUMBER" "$contents/Info.plist"
  for f in "$src"/*.lproj; do
    if [[ -e "$f" ]]; then cp -R "$f" "$contents/Resources/"; fi
  done
}

build() {
  echo "▸ FinderHere $VERSION ($BUILD_NUMBER)"
  rm -rf "$APP" "$OUT/obj"
  mkdir -p "$APP/Contents/MacOS" "$APPEX/Contents/MacOS" "$OUT/obj"

  echo "▸ 编译访达扩展"
  EXTRA=(-application-extension -framework FinderSync -Xlinker -e -Xlinker _NSExtensionMain)
  compile FinderHereExtension "$APPEX/Contents/MacOS/FinderHereExtension" Sources/Extension/*.swift
  bundle_resources Resources/Extension "$APPEX/Contents"

  echo "▸ 编译主程序"
  EXTRA=(-framework FinderSync)
  compile FinderHere "$APP/Contents/MacOS/FinderHere" Sources/App/*.swift
  bundle_resources Resources/App "$APP/Contents"

  echo "▸ 编译图标（Icon Composer → Assets.car + AppIcon.icns）"
  xcrun actool Resources/App/AppIcon.icon --compile "$APP/Contents/Resources" \
    --platform macosx --minimum-deployment-target "$MIN_OS" --app-icon AppIcon \
    --output-partial-info-plist "$OUT/obj/icon-partial.plist" \
    --output-format human-readable-text --errors --warnings >/dev/null

  echo "▸ 签名（${SIGN_IDENTITY}）"
  local ts=()
  if [[ "$SIGN_IDENTITY" != "-" ]]; then ts=(--timestamp); fi
  codesign --force --sign "$SIGN_IDENTITY" --options runtime ${ts[@]+"${ts[@]}"} \
    --entitlements Resources/Extension/Extension.entitlements "$APPEX"
  codesign --force --sign "$SIGN_IDENTITY" --options runtime ${ts[@]+"${ts[@]}"} "$APP"
  codesign --verify --deep --strict "$APP"
  echo "✓ $APP"
}

install_app() {
  local dest="$HOME/Applications/FinderHere.app"
  echo "▸ 安装到 $dest"
  mkdir -p "$HOME/Applications"
  pkill -x FinderHere 2>/dev/null || true
  rm -rf "$dest"
  cp -R "$APP" "$dest"
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$dest"
  pluginkit -a "$dest/Contents/PlugIns/FinderHereExtension.appex"
  open "$dest"   # 首次启动宿主 App 后系统才会登记扩展
  for _ in {1..10}; do
    pluginkit -m -i "$EXT_ID" | grep -q . && break
    sleep 1
  done
  pluginkit -e use -i "$EXT_ID"
  killall Finder 2>/dev/null || true
  echo "✓ 已安装。在访达工具栏右键「自定义工具栏…」，拖入 FinderHere 按钮。"
}

dist() {
  local dir="$OUT/dist" name="FinderHere-$VERSION"
  rm -rf "$dir"; mkdir -p "$dir"

  echo "▸ 打包 zip"
  ditto -c -k --keepParent "$APP" "$dir/$name.zip"

  echo "▸ 打包 dmg"
  local stage="$OUT/dmg"
  rm -rf "$stage"; mkdir -p "$stage"
  cp -R "$APP" "$stage/"
  ln -s /Applications "$stage/Applications"
  hdiutil create -quiet -volname "FinderHere" -srcfolder "$stage" -fs HFS+ \
    -format UDZO -imagekey zlib-level=9 "$dir/$name.dmg"
  rm -rf "$stage"
  if [[ "$SIGN_IDENTITY" != "-" ]]; then
    codesign --force --sign "$SIGN_IDENTITY" --timestamp "$dir/$name.dmg"
  fi

  # 有公证凭据时公证并装订（需先 xcrun notarytool store-credentials "$NOTARY_PROFILE"）
  if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    echo "▸ 公证"
    xcrun notarytool submit "$dir/$name.dmg" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$dir/$name.dmg"
  fi

  (cd "$dir" && shasum -a 256 *.zip *.dmg > SHA256SUMS.txt)
  echo "✓ $dir"; ls -lh "$dir"
}

icon_preview() {
  local ictool="$DEVELOPER_DIR/../Applications/Icon Composer.app/Contents/Executables/ictool"
  mkdir -p docs
  "$ictool" Resources/App/AppIcon.icon --export-image --output-file docs/icon.png \
    --platform macOS --rendition Default --width 512 --height 512 --scale 1 >/dev/null
  echo "✓ docs/icon.png"
}

if [[ "${1:-}" == "icon" ]]; then icon_preview; exit 0; fi

build
case "${1:-}" in
  install) install_app ;;
  dist) dist ;;
  "") ;;
  *) echo "未知命令：$1" >&2; exit 1 ;;
esac
