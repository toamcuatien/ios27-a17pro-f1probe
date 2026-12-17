#!/usr/bin/env bash
set -euxo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
CLANG="$(xcrun --find clang)"
echo "SDK=$SDK"
"$CLANG" --version

rm -rf Payload build f1probe-unsigned.ipa
mkdir -p Payload/f1probe.app

if ! "$CLANG" -arch arm64e -miphoneos-version-min=26.0 -isysroot "$SDK" \
    -fobjc-arc -fblocks -O2 \
    -framework UIKit -framework Foundation -framework IOKit -framework CoreFoundation \
    -framework CoreGraphics -framework QuartzCore main.m -o Payload/f1probe.app/f1probe; then
  echo "arm64e build failed; retrying with arm64"
  "$CLANG" -arch arm64 -miphoneos-version-min=26.0 -isysroot "$SDK" \
    -fobjc-arc -fblocks -O2 \
    -framework UIKit -framework Foundation -framework IOKit -framework CoreFoundation \
    -framework CoreGraphics -framework QuartzCore main.m -o Payload/f1probe.app/f1probe
fi

cp Info.plist Payload/f1probe.app/Info.plist
chmod +x Payload/f1probe.app/f1probe
codesign --force --sign - --timestamp=none Payload/f1probe.app || true
( cd Payload && zip -qry ../f1probe-unsigned.ipa f1probe.app )
ls -l f1probe-unsigned.ipa
