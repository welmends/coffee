#!/bin/bash
# Builds Coffee.app in Release and packages it into Coffee.dmg (drag-to-Applications).
set -euo pipefail
cd "$(dirname "$0")"

xcodebuild -project Coffee.xcodeproj -target Coffee -configuration Release SYMROOT="$PWD/build" build

STAGE="$(mktemp -d)"
cp -R build/Release/Coffee.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"

hdiutil create -volname Coffee -srcfolder "$STAGE" -ov -format UDZO Coffee.dmg
echo "Done: $PWD/Coffee.dmg"
