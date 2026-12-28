#!/bin/sh
# Stage the application before swapping files, so an open game keeps running.
set -eu
cd "$(dirname "$0")/.."
stage=$(mktemp -d "$PWD/.build/package.XXXXXX")
trap 'rm -rf "$stage"' EXIT
bundle="Dusk Relay.app"
app="$stage/$bundle/Contents"
mkdir -p "$app/MacOS" "$app/Resources" "$app/Frameworks"
cp .build/relay "$app/MacOS/relay"
cp assets/relay.wad licenses/*.txt "$app/Resources/"
if [ -f NOTICE.md ]; then cp NOTICE.md "$app/Resources/"; fi
# Include both SDL2 and its optional SDL3 compatibility runtime on Homebrew.
sdl=$(otool -L .build/relay | awk '/libSDL2.*dylib/ {print $1; exit}')
test -f "$sdl"
cp -L "$sdl" "$app/Frameworks/libSDL2.dylib"
link="@executable_path/../Frameworks/libSDL2.dylib"
install_name_tool -change "$sdl" "$link" "$app/MacOS/relay"
install_name_tool -id "@loader_path/libSDL2.dylib" "$app/Frameworks/libSDL2.dylib"
if strings "$sdl" | grep -q '@loader_path/libSDL3.dylib'; then
    cp -L "$(pkg-config --variable=libdir sdl3)/libSDL3.dylib" "$app/Frameworks/libSDL3.dylib"
    install_name_tool -id "@loader_path/libSDL3.dylib" "$app/Frameworks/libSDL3.dylib"
    cp "$(brew --prefix sdl3)/LICENSE.txt" "$app/Resources/SDL3.txt"
fi
cp "$(brew --prefix sdl2)/LICENSE.txt" "$app/Resources/SDL2.txt"
for lib in "$app"/Frameworks/*.dylib; do codesign --force --sign - "$lib"; done
icons="$stage/Station.iconset"
mkdir "$icons"
.build/relay --icon "$stage/Icon.tga"
for size in 16 32 128 256 512; do
    for scale in 1 2; do
        suffix=""
        if [ "$scale" = 2 ]; then suffix="@2x"; fi
        n=$((size*scale))
        sips -s format png -z "$n" "$n" "$stage/Icon.tga" --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
    done
done
iconutil --convert icns -o "$app/Resources/Station.icns" "$icons"
cat >"$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Dusk Relay</string>
<key>CFBundleIdentifier</key><string>local.kontur.duskrelay</string>
<key>CFBundleExecutable</key><string>relay</string>
<key>CFBundleIconFile</key><string>Station</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleShortVersionString</key><string>0.2</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$stage/$bundle"
codesign --verify --strict --deep "$stage/$bundle"
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy "$app/MacOS/relay" --smoke
if [ -e "$bundle" ]; then
    test -f "$bundle/Contents/MacOS/relay"
    mv "$bundle" "$stage/previous.app"
fi
if ! mv "$stage/$bundle" "$bundle"; then
    if [ -e "$stage/previous.app" ]; then mv "$stage/previous.app" "$bundle"; fi
    exit 1
fi
