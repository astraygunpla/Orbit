#!/bin/bash
set -eu
cd "$(dirname "$0")"
temp=$(mktemp -d)
swiftc -swift-version 5 Sources/Library.swift Sources/FaderMetrics.swift Tests/Check.swift -o "$temp/check"
"$temp/check"
swiftc -swift-version 5 Sources/{Library,Art,Model,Gamepad,Palette,Sounds}.swift Tests/PadCheck.swift -o "$temp/pad"
"$temp/pad"
swiftc -swift-version 5 Sources/{Library,Art,Model,Gamepad,Palette}.swift Tests/CustomCheck.swift -o "$temp/custom"
"$temp/custom"
swiftc -swift-version 5 Sources/OrbitIcons.swift Tests/IconsCheck.swift -o "$temp/icons"
"$temp/icons"
