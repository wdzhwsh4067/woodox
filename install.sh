#!/bin/sh
# Installs the latest Woodox app and the woodox command. No sudo.
set -eu
base="https://github.com/wdzhwsh4067/woodox/releases/latest/download"
[ "$(uname -s)" = Darwin ] || { echo "Woodox needs macOS 14 or later."; exit 1; }
[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || { echo "Woodox needs macOS 14 or later."; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$base/woodox-macos.zip" -o "$tmp/woodox-macos.zip"
curl -fsSL "$base/SHA256SUMS" -o "$tmp/SHA256SUMS"
(cd "$tmp" && grep ' woodox-macos.zip$' SHA256SUMS > zip.sum && shasum -a 256 -c zip.sum >/dev/null) || { echo "Checksum does not match. Nothing was installed."; exit 1; }
unzip -q "$tmp/woodox-macos.zip" -d "$tmp"
apps=/Applications
[ -w "$apps" ] || apps="$HOME/Applications"
mkdir -p "$apps" "$HOME/.local/bin"
rm -rf "$apps/Woodox.app"
ditto "$tmp/Woodox.app" "$apps/Woodox.app"
install -m 755 "$tmp/woodox" "$HOME/.local/bin/woodox"
echo "Installed: $apps/Woodox.app and $HOME/.local/bin/woodox"
echo "Start it with: open \"$apps/Woodox.app\""
if [ -d "$apps/YoDive.app" ]; then
  echo "Woodox used to be called YoDive. Quit the old app and delete $apps/YoDive.app: both listen for the same shortcut."
fi
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) echo "To use the command as just 'woodox', add this line to ~/.zshrc:"
     echo "  export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac
