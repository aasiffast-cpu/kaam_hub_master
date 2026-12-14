#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

# Clone Flutter stable SDK if not already cached
if [ ! -d "flutter" ]; then
  echo "Cloning Flutter SDK..."
  git clone https://github.com/flutter/flutter.git -b stable --depth 1
fi

# Set PATH to include Flutter
export PATH="$PATH:`pwd`/flutter/bin"

# Display Flutter doctor status
echo "Checking Flutter environment..."
flutter doctor

# Build Flutter Web Release
echo "Building Flutter Web application..."
flutter build web --release
