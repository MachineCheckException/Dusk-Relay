#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
dest="$PWD/Dusk-Relay-macOS-$(uname -m).zip"
tmp="$(mktemp -d "$PWD/.build/archive.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
dir="$tmp/Dusk Relay"
mkdir -p "$dir/assets"
ditto 'Dusk Relay.app' "$dir/Dusk Relay.app"
cp -R src native tests tools docs licenses Makefile README.md NOTICE.md LICENSE .gitignore "$dir/"
cp assets/base.lmp "$dir/assets/"
ditto -c -k --keepParent --norsrc "$dir" "$tmp/game.zip"
ditto -x -k "$tmp/game.zip" "$tmp/unpack"
built="$tmp/unpack/Dusk Relay/Dusk Relay.app"
codesign --verify --strict --deep "$built"
"$built/Contents/MacOS/relay" --test
mv "$tmp/game.zip" "$dest"
echo "$dest"
