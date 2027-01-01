#!/bin/bash
# Builds "Quack in Toronto Seasons.saver" into ./build.
#   ./build.sh install    build it for this Mac, and put it in ~/Library/Screen Savers
#   ./build.sh            build it for every Mac (Apple silicon and Intel), and the off-screen test harness too
set -euo pipefail
cd "$(dirname "$0")"

NAME="Quack in Toronto Seasons"
MODULE="QuackSeasons"
MIN_OS="12.0"
OUT="build"
SAVER="$OUT/$NAME.saver"
SDK="$(xcrun --sdk macosx --show-sdk-path)"

# What this Mac is, even if the terminal is running under Rosetta.
if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" = 1 ]; then NATIVE=arm64 OTHER=x86_64; else NATIVE=x86_64 OTHER=arm64; fi
INSTALL=""
if [ "${1:-}" = "install" ]; then INSTALL=yes; fi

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
slice "$NATIVE" & MINE=$!
if [ -z "$INSTALL" ]; then
  slice "$OTHER" > "$OUT/obj/$OTHER.log" 2>&1 & THEIRS=$!
  harness & TEST=$!
fi
wait $MINE
SLICES=("$OUT/obj/$MODULE-$NATIVE")
if [ -z "$INSTALL" ]; then
  # Newer command line tools cannot build for Intel. That only matters for a copy to give to other people.
  if wait $THEIRS; then
    SLICES+=("$OUT/obj/$MODULE-$OTHER")
  else
    echo "Note: these developer tools cannot build for $OTHER, so this copy is for $NATIVE Macs only ($OUT/obj/$OTHER.log says why)."
  fi
  wait $TEST
fi

lipo -create "${SLICES[@]}" -output "$SAVER/Contents/MacOS/$MODULE"
cp Info.plist "$SAVER/Contents/Info.plist"
if [ -f Resources/thumbnail.png ]; then cp Resources/thumbnail*.png "$SAVER/Contents/Resources/"; fi
codesign --force --sign - "$SAVER"

echo "Built $SAVER"
lipo -archs "$SAVER/Contents/MacOS/$MODULE"

if [ -n "$INSTALL" ]; then
  DEST="$HOME/Library/Screen Savers"
  mkdir -p "$DEST"
  rm -rf "$DEST/$NAME.saver"
  cp -R "$SAVER" "$DEST/"
  echo "Installed to $DEST/$NAME.saver"
fi
