#!/bin/bash
# Builds "Quack in Toronto.saver" into ./build.
#   ./build.sh install    build it for this Mac, and put it in ~/Library/Screen Savers
#   ./build.sh            build it for every Mac (Apple silicon and Intel), and the off-screen test harness too
#                         (needs Xcode: the newer command line tools on their own cannot build for Intel)
set -euo pipefail
cd "$(dirname "$0")"

NAME="Quack in Toronto"
MODULE="QuackInToronto"
MIN_OS="12.0"
OUT="build"
SAVER="$OUT/$NAME.saver"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
SWIFT_LIBS="$(dirname "$(xcrun --find swiftc)")/../lib/swift/macosx"

rm -rf "$OUT"
mkdir -p "$OUT/obj" "$SAVER/Contents/MacOS" "$SAVER/Contents/Resources"

ARCHS=(arm64 x86_64)
if [ "${1:-}" = "install" ]; then       # just what this Mac is, even if the terminal is running under Rosetta
  if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" = 1 ]; then ARCHS=(arm64); else ARCHS=(x86_64); fi
fi

SLICES=()
for ARCH in "${ARCHS[@]}"; do
  TARGET="$ARCH-apple-macos$MIN_OS"
  xcrun swiftc -O -wmo -swift-version 5 -parse-as-library -module-name "$MODULE" \
    -target "$TARGET" -sdk "$SDK" -emit-object -o "$OUT/obj/$ARCH.o" Sources/*.swift
  xcrun clang -bundle -target "$TARGET" -isysroot "$SDK" "$OUT/obj/$ARCH.o" -o "$OUT/obj/$MODULE-$ARCH" \
    -L "$SDK/usr/lib/swift" -L "$SWIFT_LIBS" -Wl,-rpath,/usr/lib/swift \
    -framework ScreenSaver -framework AppKit -framework QuartzCore -framework CoreText -framework CoreGraphics
  SLICES+=("$OUT/obj/$MODULE-$ARCH")
done
lipo -create "${SLICES[@]}" -output "$SAVER/Contents/MacOS/$MODULE"
cp Info.plist "$SAVER/Contents/Info.plist"
if [ -f Resources/thumbnail.png ]; then cp Resources/thumbnail*.png "$SAVER/Contents/Resources/"; fi
codesign --force --sign - "$SAVER"

# Test harness (native architecture only).
if [ "${1:-}" != "install" ]; then
  xcrun swiftc -O -wmo -swift-version 5 -module-name harness -sdk "$SDK" -o "$OUT/harness" Sources/*.swift Tools/main.swift
fi

echo "Built $SAVER"
lipo -archs "$SAVER/Contents/MacOS/$MODULE"

if [ "${1:-}" = "install" ]; then
  DEST="$HOME/Library/Screen Savers"
  mkdir -p "$DEST"
  rm -rf "$DEST/$NAME.saver"
  cp -R "$SAVER" "$DEST/"
  echo "Installed to $DEST/$NAME.saver"
fi
