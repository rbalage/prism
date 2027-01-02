#!/bin/sh
# Build, test and package Prism.app (universal arm64 + x86_64).
# Usage:
#   scripts/build.sh                    build universal app into build/Prism.app
#   scripts/build.sh --install          build + install arm64-only app to ~/Applications (recommended on Apple Silicon)
#   scripts/build.sh --install-universal  build + install universal app (for Intel Macs too)
set -eu
cd "$(dirname "$0")/.."
ROOT=$(pwd)

DO_INSTALL=0
INSTALL_UNIVERSAL=0
for arg in "$@"; do
    case "$arg" in
        --install) DO_INSTALL=1 ;;
        --install-universal) DO_INSTALL=1; INSTALL_UNIVERSAL=1 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

BLOOD="${BLOOD:-}"
if [ -z "$BLOOD" ]; then
    for cand in \
        "$HOME/.blood/toolchains/v0.0.25/blood" \
        "$HOME/CODE/BLOODSHOT/.toolchain/blood-0.0.23-f3fc22cb0/bin/blood" \
        "$(command -v blood 2>/dev/null || true)"; do
        if [ -n "$cand" ] && [ -x "$cand" ] && "$cand" --help 2>&1 | grep -q "usage: blood \[options\]"; then
            BLOOD="$cand"
            break
        fi
    done
fi
if [ -z "$BLOOD" ]; then
    echo "Blood compiler not found. Set BLOOD=/path/to/blood." >&2
    exit 1
fi
echo "Using Blood: $BLOOD"

APP="$ROOT/build/Prism.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Blood scans every .blood file under the workspace root. The repository also
# contains standalone film generator scripts under video/ that depend on an
# external Bloodshot package, so run the app check/tests/build from a small
# shadow workspace containing only package.blood and src/.
BUILD_WS="$ROOT/build/blood-src"
rm -rf "$BUILD_WS"
mkdir -p "$BUILD_WS"
cp "$ROOT/package.blood" "$BUILD_WS/package.blood"
cp -R "$ROOT/src" "$BUILD_WS/src"

(
    cd "$BUILD_WS"
    echo "== blood check"
    "$BLOOD" check
    echo "== blood test"
    "$BLOOD" test
    echo "== release build (arm64)"
    "$BLOOD" build --release -o "$APP/Contents/MacOS/prism-arm64"

    if "$BLOOD" build --release --target x86_64-apple-macos -o "$APP/Contents/MacOS/prism-x86_64" >/tmp/prism-x86-build.log 2>&1; then
        echo "== release build (x86_64) + universal lipo"
        lipo -create "$APP/Contents/MacOS/prism-arm64" "$APP/Contents/MacOS/prism-x86_64" -output "$APP/Contents/MacOS/prism"
        rm -f "$APP/Contents/MacOS/prism-arm64" "$APP/Contents/MacOS/prism-x86_64"
    else
        echo "warning: x86_64 slice unavailable with this compiler; shipping arm64 only" >&2
        sed -n '1,5p' /tmp/prism-x86-build.log >&2 || true
        mv "$APP/Contents/MacOS/prism-arm64" "$APP/Contents/MacOS/prism"
    fi
)

cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
cp "$ROOT/THIRD_PARTY_NOTICES.md" "$APP/Contents/Resources/THIRD_PARTY_NOTICES.md"
echo "== build fan helper (universal)"
clang -O2 -arch arm64 -arch x86_64 -o "$APP/Contents/Resources/prism-fanhelper" "$ROOT/src/mac/prism_fanhelper.c" -framework IOKit -framework CoreFoundation
codesign --force --sign - "$APP/Contents/Resources/prism-fanhelper" >/dev/null 2>&1 || true
codesign --force --sign - "$APP" >/dev/null 2>&1 || true
echo "Built $APP"
lipo -info "$APP/Contents/MacOS/prism" 2>/dev/null || true

if [ "$DO_INSTALL" = "1" ]; then
    mkdir -p "$HOME/Applications"
    rm -rf "$HOME/Applications/Prism.app"
    cp -R "$APP" "$HOME/Applications/Prism.app"
    INSTALLED="$HOME/Applications/Prism.app"
    if [ "$INSTALL_UNIVERSAL" = "0" ]; then
        # Recommended on Apple Silicon: keep the local install arm64-only so macOS
        # never sees an Intel slice to warn about (macOS 27+ warns after Rosetta launches).
        ARCHS=$(lipo -archs "$INSTALLED/Contents/MacOS/prism" 2>/dev/null || true)
        case " $ARCHS " in
            *" x86_64 "*)
                lipo -thin arm64 "$INSTALLED/Contents/MacOS/prism" -output "$INSTALLED/Contents/MacOS/prism.arm64"
                mv "$INSTALLED/Contents/MacOS/prism.arm64" "$INSTALLED/Contents/MacOS/prism"
                codesign --force --sign - "$INSTALLED" >/dev/null 2>&1 || true
                ;;
        esac
    fi
    echo "Installed $INSTALLED"
    lipo -info "$INSTALLED/Contents/MacOS/prism" 2>/dev/null || true
    echo "Universal build for Intel Macs remains at $APP"
fi
