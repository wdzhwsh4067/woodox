#!/bin/sh
# Builds dist/YoDive.app, the yodive command, a DMG and a zip, for Apple silicon and Intel.
set -eu
cd "$(dirname "$0")/.."
swift build -c release --arch arm64 --arch x86_64
bin=$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)
rm -rf dist && mkdir -p dist/YoDive.app/Contents/MacOS dist/YoDive.app/Contents/Resources
cp "$bin/YoDiveApp" dist/YoDive.app/Contents/MacOS/
cp App/Info.plist dist/YoDive.app/Contents/
cp App/AppIcon.icns App/logo.png LICENSE dist/YoDive.app/Contents/Resources/
cp "$bin/yodive" dist/
# Set YODIVE_SIGN to a Developer ID to sign for real. The default is an ad-hoc signature.
codesign --force --sign "${YODIVE_SIGN:--}" dist/YoDive.app
codesign --force --sign "${YODIVE_SIGN:--}" -i io.github.wdzhwsh4067.yodive.cli dist/yodive
codesign --verify --strict dist/YoDive.app
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -R dist/YoDive.app "$stage/" && ln -s /Applications "$stage/Applications"
hdiutil create -quiet -volname YoDive -srcfolder "$stage" -format UDZO dist/YoDive.dmg
(cd dist && ditto -c -k --keepParent YoDive.app app.zip && zip -qry yodive-macos.zip YoDive.app yodive && rm app.zip)
(cd dist && shasum -a 256 YoDive.dmg yodive-macos.zip > SHA256SUMS)
ls -lh dist
