#!/bin/bash
# Builds "Toronto Metal Spike.saver" (universal: Apple silicon + Intel) and its test harness.
#   ./build.sh            build everything into ./build
#   ./build.sh install    build, then copy the saver into ~/Library/Screen Savers
#
# This is the Metal proof of concept. It reuses the art code of Quack in Toronto as it stands
# (compiled in from ../QuackInToronto/Sources, which is never modified) and replaces only the
# part that puts the picture on screen.
set -euo pipefail
cd "$(dirname "$0")"

NAME="Toronto Metal Spike"
MODULE="TorontoMetal"
MIN_OS="14.0"
OUT="build"
SAVER="$OUT/$NAME.saver"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
SWIFT_LIBS="$(dirname "$(xcrun --find swiftc)")/../lib/swift/macosx"

# The art, minus the layer-based saver's own view class.
ART=()
for f in ../QuackInToronto/Sources/*.swift; do
  [ "$(basename "$f")" = "QuackInTorontoView.swift" ] || ART+=("$f")
done

rm -rf "$OUT"
mkdir -p "$OUT/obj" "$SAVER/Contents/MacOS" "$SAVER/Contents/Resources"

SLICES=()
for ARCH in arm64 x86_64; do
  TARGET="$ARCH-apple-macos$MIN_OS"
  xcrun swiftc -O -wmo -swift-version 5 -parse-as-library -module-name "$MODULE" \
    -target "$TARGET" -sdk "$SDK" -emit-object -o "$OUT/obj/$ARCH.o" Sources/*.swift "${ART[@]}"
  xcrun clang -bundle -target "$TARGET" -isysroot "$SDK" "$OUT/obj/$ARCH.o" -o "$OUT/obj/$MODULE-$ARCH" \
    -L "$SDK/usr/lib/swift" -L "$SWIFT_LIBS" -Wl,-rpath,/usr/lib/swift \
    -framework ScreenSaver -framework AppKit -framework QuartzCore -framework CoreText -framework CoreGraphics -framework Metal
  SLICES+=("$OUT/obj/$MODULE-$ARCH")
done
lipo -create "${SLICES[@]}" -output "$SAVER/Contents/MacOS/$MODULE"
cp Info.plist "$SAVER/Contents/Info.plist"
codesign --force --sign - "$SAVER"

# Test harness (native architecture only).
xcrun swiftc -O -wmo -swift-version 5 -module-name harness -target "$(uname -m)-apple-macos$MIN_OS" -sdk "$SDK" \
  -o "$OUT/harness" Sources/*.swift "${ART[@]}" Tools/main.swift

echo "Built $SAVER"
lipo -archs "$SAVER/Contents/MacOS/$MODULE"

if [ "${1:-}" = "install" ]; then
  DEST="$HOME/Library/Screen Savers"
  mkdir -p "$DEST"
  rm -rf "$DEST/$NAME.saver"
  cp -R "$SAVER" "$DEST/"
  echo "Installed to $DEST/$NAME.saver"
fi
