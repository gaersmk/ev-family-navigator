#!/bin/sh
# What is necessary before a human runs this on a Mac: verify the whole repo builds.
# Run on macOS with Xcode 16 + .NET 9 SDK installed. Exits non-zero on first failure.
set -e
echo "== .NET =="
dotnet --version
dotnet build apps/backend/EVFamilyNavigator.sln -c Release
dotnet test apps/backend/EVFamilyNavigator.sln -c Release --no-build
echo "== iOS (XcodeGen + xcodebuild) =="
xcodegen --spec apps/ios/project.yml
xcodebuild -project apps/ios/EVFamilyNavigator.xcodeproj -scheme EVFamilyNavigator -destination 'platform=iOS Simulator,name=iPhone 16' build test
echo "== Docker =="
docker compose -f infra/docker/docker-compose.yml config -q
echo "ALL CHECKS PASSED"
