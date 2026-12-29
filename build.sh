#!/bin/bash
set -eu
cd "$(dirname "$0")"
out="${1:-build}/Orbit.app/Contents"
mkdir -p "$out/MacOS" "$out/Resources"
cp Info.plist "$out/"
cp -R Art/* "$out/Resources/"

compile() {
    swiftc -swift-version 5 -target "$1-apple-macosx14.0" -O Sources/*.swift -o "$2"
}

if [[ "${UNIVERSAL:-0}" == 1 ]]; then
    temp=$(mktemp -d)
    trap 'rm -f "$temp/arm64" "$temp/x86_64"; rmdir "$temp"' EXIT
    compile arm64 "$temp/arm64"
    compile x86_64 "$temp/x86_64"
    lipo -create "$temp/arm64" "$temp/x86_64" -output "$out/MacOS/Orbit"
else
    compile "$(uname -m)" "$out/MacOS/Orbit"
fi
codesign --force --sign - "$out/.."
codesign --verify --strict "$out/.."
