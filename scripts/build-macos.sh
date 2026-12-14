#!/bin/bash
# Build "Dukto In Show" for macOS (Apple Silicon) and package it as a .dmg.
# Requires: brew install cmake qt
set -euo pipefail
cd "$(dirname "$0")/.."

QT_PREFIX="$(brew --prefix qt)"
ARCH="${ARCH:-$(uname -m)}"
APP_NAME="Dukto In Show"
SIGN_ID="${SIGN_ID:--}"   # "-" = ad-hoc; set SIGN_ID="Apple Development: ..." for a real signature

cmake -B build -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_OSX_ARCHITECTURES="$ARCH" \
      -DCMAKE_PREFIX_PATH="$QT_PREFIX"
cmake --build build -j"$(sysctl -n hw.ncpu)"

rm -rf dist && mkdir -p dist
ditto build/dukto.app "dist/$APP_NAME.app"
"$QT_PREFIX/bin/macdeployqt" "dist/$APP_NAME.app" -qmldir=qml/new
xattr -cr "dist/$APP_NAME.app"
codesign --force --deep --options runtime -s "$SIGN_ID" "dist/$APP_NAME.app"
codesign --verify --deep --strict "dist/$APP_NAME.app"

hdiutil create -volname "$APP_NAME" -srcfolder "dist/$APP_NAME.app" -ov -format UDZO "dist/DuktoInShow-macos-$ARCH.dmg" >/dev/null
echo "OK: dist/$APP_NAME.app  dist/DuktoInShow-macos-$ARCH.dmg"
