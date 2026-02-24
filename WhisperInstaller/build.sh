#!/bin/bash

# WhisperInstaller Build Script
# This script builds the WhisperInstaller macOS app

set -e

echo "=========================================="
echo "  WhisperInstaller Build Script"
echo "=========================================="
echo ""

# Check if XcodeGen is installed
if ! command -v xcodegen &> /dev/null; then
    echo "Error: XcodeGen is not installed."
    echo "Please install it with: brew install xcodegen"
    exit 1
fi

# Navigate to the WhisperInstaller directory
cd "$(dirname "$0")"

# Generate Xcode project
echo "Generating Xcode project..."
xcodegen generate

# Build the project
echo ""
echo "Building WhisperInstaller..."
xcodebuild -project WhisperInstaller.xcodeproj -scheme WhisperInstaller -configuration Debug build

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "  Build Successful!"
    echo "=========================================="
    echo ""
    echo "To run the app, execute:"
    echo "  open build/Debug/WhisperInstaller.app"
    echo ""
else
    echo ""
    echo "=========================================="
    echo "  Build Failed!"
    echo "=========================================="
    exit 1
fi
