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

# Build Flutter Web Release with Cloudinary dual-storage config
CLOUDINARY_CLOUD_NAME="${CLOUDINARY_CLOUD_NAME:-csl3fcnb}"
CLOUDINARY_UPLOAD_PRESET="${CLOUDINARY_UPLOAD_PRESET:-kaam_hub_master}"

echo "Building Flutter Web application..."
flutter build web --release \
  --dart-define=CLOUDINARY_CLOUD_NAME="$CLOUDINARY_CLOUD_NAME" \
  --dart-define=CLOUDINARY_UPLOAD_PRESET="$CLOUDINARY_UPLOAD_PRESET"
