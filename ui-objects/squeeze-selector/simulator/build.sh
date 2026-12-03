#!/bin/sh
# Builds the simulator into compiled/Squeeze Selector.app (Apple silicon, macOS 13 or later).
set -e
cd "$(dirname "$0")"
app="compiled/Squeeze Selector.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/Info.plist"
swiftc -O -parse-as-library -target arm64-apple-macos13.0 SqueezeSelector.swift -o "$app/Contents/MacOS/SqueezeSelector"
codesign -s - -f "$app"
echo "Built $app"
