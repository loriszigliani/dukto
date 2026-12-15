#!/bin/bash
# Build "LanBucket" for macOS (Apple Silicon) and package it as a .dmg.
# Requires: brew install cmake qt
set -euo pipefail
cd "$(dirname "$0")/.."

QT_PREFIX="$(brew --prefix qt)"
ARCH="${ARCH:-$(uname -m)}"
APP_NAME="LanBucket"
SIGN_ID="${SIGN_ID:--}"   # "-" = ad-hoc; set SIGN_ID="Apple Development: ..." for a real signature

cmake -B build -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_OSX_ARCHITECTURES="$ARCH" \
      -DUSE_UPDATER=ON \
      -DCMAKE_PREFIX_PATH="$QT_PREFIX"
cmake --build build -j"$(sysctl -n hw.ncpu)"

rm -rf dist && mkdir -p dist
ditto build/dukto.app "dist/$APP_NAME.app"
"$QT_PREFIX/bin/macdeployqt" "dist/$APP_NAME.app" -qmldir=qml/new
xattr -cr "dist/$APP_NAME.app"
# SIGN_KEYCHAIN: keychain holding SIGN_ID (CI imports the self-signed certificate there)
codesign --force --deep --options runtime ${SIGN_KEYCHAIN:+--keychain "$SIGN_KEYCHAIN"} -s "$SIGN_ID" "dist/$APP_NAME.app"
codesign --verify --deep --strict "dist/$APP_NAME.app"

hdiutil create -volname "$APP_NAME" -srcfolder "dist/$APP_NAME.app" -ov -format UDZO "dist/LanBucket-macos-$ARCH.dmg" >/dev/null
# zip used by the in-app updater
ditto -c -k --keepParent "dist/$APP_NAME.app" "dist/LanBucket-macos-$ARCH.zip"
echo "OK: dist/$APP_NAME.app  dist/LanBucket-macos-$ARCH.dmg  dist/LanBucket-macos-$ARCH.zip"
