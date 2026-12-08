#!/bin/sh
# Requires XcodeGen (`brew install xcodegen`). Generates apps/ios/EVFamilyNavigator.xcodeproj from project.yml (Phase 3).
set -e
xcodegen --spec apps/ios/project.yml
echo "Xcode project generated."
