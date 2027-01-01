#!/bin/bash
# Builds "Quack in Toronto Seasons.saver" (universal: Apple silicon + Intel) and the off-screen test harness.
#   ./build.sh            build everything into ./build
#   ./build.sh install    build, then copy the saver into ~/Library/Screen Savers
set -euo pipefail
cd "$(dirname "$0")"

NAME="Quack in Toronto Seasons"
MODULE="QuackSeasons"
MIN_OS="12.0"
OUT="build"
SAVER="$OUT/$NAME.saver"
SDK="$(xcrun --sdk macosx --show-sdk-path)"

rm -rf "$OUT"
mkdir -p "$OUT/obj" "$SAVER/Contents/MacOS" "$SAVER/Contents/Resources"

# The two architectures and the harness do not depend on each other, so they are built side by side.
slice() {
  local ARCH="$1" TARGET="$1-apple-macos$MIN_OS"
  xcrun swiftc -O -wmo -num-threads 3 -swift-version 5 -parse-as-library -module-name "$MODULE" \
    -target "$TARGET" -sdk "$SDK" -emit-library -Xlinker -bundle -o "$OUT/obj/$MODULE-$ARCH" \
    -module-cache-path "$OUT/obj/cache-$ARCH" Sources/*.swift \
    -framework ScreenSaver -framework AppKit -framework QuartzCore -framework CoreText -framework CoreGraphics
}
harness() {                                             # native architecture only
  xcrun swiftc -O -wmo -num-threads 3 -swift-version 5 -module-name harness -sdk "$SDK" \
    -module-cache-path "$OUT/obj/cache-harness" -o "$OUT/harness" Sources/*.swift Tools/*.swift
}
slice arm64 & ARM=$!
slice x86_64 & INTEL=$!
harness & TEST=$!
wait $ARM; wait $INTEL; wait $TEST

lipo -create "$OUT/obj/$MODULE-arm64" "$OUT/obj/$MODULE-x86_64" -output "$SAVER/Contents/MacOS/$MODULE"
cp Info.plist "$SAVER/Contents/Info.plist"
if [ -f Resources/thumbnail.png ]; then cp Resources/thumbnail*.png "$SAVER/Contents/Resources/"; fi
codesign --force --sign - "$SAVER"

echo "Built $SAVER"
lipo -archs "$SAVER/Contents/MacOS/$MODULE"

if [ "${1:-}" = "install" ]; then
  DEST="$HOME/Library/Screen Savers"
  mkdir -p "$DEST"
  rm -rf "$DEST/$NAME.saver"
  cp -R "$SAVER" "$DEST/"
  echo "Installed to $DEST/$NAME.saver"
fi
