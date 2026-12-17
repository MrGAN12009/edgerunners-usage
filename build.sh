#!/bin/sh
set -eu
cd "$(dirname "$0")"
app=.build/EdgerunnersUsage.app/Contents
mkdir -p "$app/MacOS"
export MACOSX_DEPLOYMENT_TARGET=13.0
swiftc Tests.swift Limits.swift BoundedRunner.swift -o .build/tests
.build/tests
swiftc -O App.swift Limits.swift BoundedRunner.swift -o "$app/MacOS/EdgerunnersUsage"
cp Info.plist "$app/Info.plist"
codesign -fs - .build/EdgerunnersUsage.app
