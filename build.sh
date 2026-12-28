#!/bin/bash
set -eu
cd "$(dirname "$0")"
out="${1:-build}/Orbit.app/Contents"
mkdir -p "$out/MacOS" "$out/Resources"
cp Info.plist "$out/"
cp -R Art/* "$out/Resources/"
flags=(-O)
if [[ "${2:-}" = preview ]]; then
  flags=(-D PREVIEW)
  plutil -replace CFBundleIdentifier -string local.orbit.preview "$out/Info.plist"
fi
swiftc -swift-version 5 -target "$(uname -m)-apple-macosx14.0" "${flags[@]}" Sources/*.swift -o "$out/MacOS/Orbit"
codesign --force --sign - "$out/.."
codesign --verify --strict "$out/.."
