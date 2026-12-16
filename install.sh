#!/bin/sh
# Installs the latest YoDive app and the yodive command. No sudo.
set -eu
base="https://github.com/wdzhwsh4067/yodive/releases/latest/download"
[ "$(uname -s)" = Darwin ] || { echo "YoDive needs macOS 14 or later."; exit 1; }
[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || { echo "YoDive needs macOS 14 or later."; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$base/yodive-macos.zip" -o "$tmp/yodive-macos.zip"
curl -fsSL "$base/SHA256SUMS" -o "$tmp/SHA256SUMS"
(cd "$tmp" && grep ' yodive-macos.zip$' SHA256SUMS > zip.sum && shasum -a 256 -c zip.sum >/dev/null) || { echo "Checksum does not match. Nothing was installed."; exit 1; }
unzip -q "$tmp/yodive-macos.zip" -d "$tmp"
apps=/Applications
[ -w "$apps" ] || apps="$HOME/Applications"
mkdir -p "$apps" "$HOME/.local/bin"
rm -rf "$apps/YoDive.app"
ditto "$tmp/YoDive.app" "$apps/YoDive.app"
install -m 755 "$tmp/yodive" "$HOME/.local/bin/yodive"
echo "Installed: $apps/YoDive.app and $HOME/.local/bin/yodive"
echo "Start it with: open \"$apps/YoDive.app\""
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) echo "To use the command as just 'yodive', add this line to ~/.zshrc:"
     echo "  export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac
