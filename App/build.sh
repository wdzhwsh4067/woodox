#!/bin/sh
# Builds dist/Woodox.app, the woodox command, a DMG and a zip, for Apple silicon and Intel.
set -eu
cd "$(dirname "$0")/.."
swift build -c release --arch arm64 --arch x86_64
bin=$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)
rm -rf dist && mkdir -p dist/Woodox.app/Contents/MacOS dist/Woodox.app/Contents/Resources
cp "$bin/WoodoxApp" dist/Woodox.app/Contents/MacOS/
cp App/Info.plist dist/Woodox.app/Contents/
cp App/AppIcon.icns App/logo.png LICENSE dist/Woodox.app/Contents/Resources/
cp "$bin/woodox" dist/
# Set WOODOX_SIGN to a Developer ID to sign for real. The default is an ad-hoc signature.
codesign --force --sign "${WOODOX_SIGN:--}" dist/Woodox.app
codesign --force --sign "${WOODOX_SIGN:--}" -i io.github.wdzhwsh4067.woodox.cli dist/woodox
codesign --verify --strict dist/Woodox.app
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -R dist/Woodox.app "$stage/" && ln -s /Applications "$stage/Applications"
hdiutil create -quiet -volname Woodox -srcfolder "$stage" -format UDZO dist/Woodox.dmg
(cd dist && ditto -c -k --keepParent Woodox.app app.zip && zip -qry woodox-macos.zip Woodox.app woodox && rm app.zip)
(cd dist && shasum -a 256 Woodox.dmg woodox-macos.zip > SHA256SUMS)
ls -lh dist
