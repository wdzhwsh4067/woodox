#!/bin/sh
# Installs the latest YoDive release to ~/.local/bin. No sudo.
set -eu
base="https://github.com/wdzhwsh4067/yodive/releases/latest/download"
[ "$(uname -s)" = Darwin ] || { echo "YoDive needs macOS 14 or later."; exit 1; }
[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || { echo "YoDive needs macOS 14 or later."; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$base/yodive-macos.zip" -o "$tmp/yodive-macos.zip"
curl -fsSL "$base/SHA256SUMS" -o "$tmp/SHA256SUMS"
(cd "$tmp" && shasum -a 256 -c SHA256SUMS >/dev/null) || { echo "Checksum does not match. Nothing was installed."; exit 1; }
unzip -q "$tmp/yodive-macos.zip" -d "$tmp"
mkdir -p "$HOME/.local/bin"
install -m 755 "$tmp/yodive" "$HOME/.local/bin/yodive"
echo "Installed: $HOME/.local/bin/yodive"
case ":$PATH:" in
  *":$HOME/.local/bin:"*) echo "Next: yodive doctor" ;;
  *) echo "Next: $HOME/.local/bin/yodive doctor"
     echo "To run it as just 'yodive', add this line to ~/.zshrc:"
     echo "  export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac
