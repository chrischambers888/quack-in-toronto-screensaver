#!/bin/bash
# Builds "Quack in Toronto Lean.saver": the same saver as ../QuackInToronto, but with its bitmaps
# held in shared surfaces so they are kept in memory once instead of twice. A test copy that
# installs beside the original and never touches it.
#
# Only the files that differ live here (Sources/). Everything else is compiled straight from
# ../QuackInToronto/Sources.
#
#   ./build.sh            build everything into ./build
#   ./build.sh install    build, then copy the saver into ~/Library/Screen Savers
set -euo pipefail
cd "$(dirname "$0")"

NAME="Quack in Toronto Lean"
MODULE="QuackInTorontoLean"
MIN_OS="12.0"
OUT="build"
SAVER="$OUT/$NAME.saver"
ORIG="../QuackInToronto"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
SWIFT_LIBS="$(dirname "$(xcrun --find swiftc)")/../lib/swift/macosx"

# The original's sources, minus the ones replaced here.
SRC=()
for f in "$ORIG"/Sources/*.swift; do
  case "$(basename "$f")" in
    Util.swift|Sky.swift|Snow.swift|QuackInTorontoView.swift) ;;
    *) SRC+=("$f") ;;
  esac
done
SRC+=(Sources/*.swift)

rm -rf "$OUT"
mkdir -p "$OUT/obj" "$SAVER/Contents/MacOS" "$SAVER/Contents/Resources"

SLICES=()
for ARCH in arm64 x86_64; do
  TARGET="$ARCH-apple-macos$MIN_OS"
  xcrun swiftc -O -wmo -swift-version 5 -parse-as-library -module-name "$MODULE" \
    -target "$TARGET" -sdk "$SDK" -emit-object -o "$OUT/obj/$ARCH.o" "${SRC[@]}"
  xcrun clang -bundle -target "$TARGET" -isysroot "$SDK" "$OUT/obj/$ARCH.o" -o "$OUT/obj/$MODULE-$ARCH" \
    -L "$SDK/usr/lib/swift" -L "$SWIFT_LIBS" -Wl,-rpath,/usr/lib/swift \
    -framework ScreenSaver -framework AppKit -framework QuartzCore -framework CoreText -framework CoreGraphics \
    -framework IOSurface
  SLICES+=("$OUT/obj/$MODULE-$ARCH")
done
lipo -create "${SLICES[@]}" -output "$SAVER/Contents/MacOS/$MODULE"
cp Info.plist "$SAVER/Contents/Info.plist"
if [ -f "$ORIG/Resources/thumbnail.png" ]; then cp "$ORIG"/Resources/thumbnail*.png "$SAVER/Contents/Resources/"; fi
codesign --force --sign - "$SAVER"

# Test harness (native architecture only), the original's, built against these sources.
xcrun swiftc -O -wmo -swift-version 5 -module-name harness -sdk "$SDK" -o "$OUT/harness" "${SRC[@]}" "$ORIG/Tools/main.swift"

echo "Built $SAVER"
lipo -archs "$SAVER/Contents/MacOS/$MODULE"

if [ "${1:-}" = "install" ]; then
  DEST="$HOME/Library/Screen Savers"
  mkdir -p "$DEST"
  rm -rf "$DEST/$NAME.saver"
  cp -R "$SAVER" "$DEST/"
  echo "Installed to $DEST/$NAME.saver"
fi
