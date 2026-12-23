#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_ROOT="$ROOT_DIR/.build/mediaremote-adapter"
VENDOR_DIR="$ROOT_DIR/Vendor/MediaRemoteAdapter"
UPSTREAM_COMMIT="9e9dcbe4f05e322a35e818c256b3e960c3a74f28"
ARCHIVE="$BUILD_ROOT/upstream.tar.gz"

if ! command -v cmake >/dev/null 2>&1; then
  echo "CMake is required. Install it with: brew install cmake" >&2
  exit 1
fi

mkdir -p "$BUILD_ROOT" "$VENDOR_DIR"
rm -rf "$BUILD_ROOT"/mediaremote-adapter-*
mkdir -f "$ARCHIVE" 2>/dev/null || true
curl --fail --location --retry 3 --silent --show-error \
  "https://github.com/ungive/mediaremote-adapter/archive/$UPSTREAM_COMMIT.tar.gz" \
  --output "$ARCHIVE"

tar -xzf "$ARCHIVE" -C "$BUILD_ROOT"
SOURCE_DIR="$BUILD_ROOT/mediaremote-adapter-$UPSTREAM_COMMIT"
if [[ ! -d "$SOURCE_DIR" ]]; then
  echo "Could not locate extracted MediaRemote Adapter source." >&2
  exit 1
fi

cmake -S "$SOURCE_DIR" -B "$BUILD_ROOT/build" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64"
cmake --build "$BUILD_ROOT/build" --config Release --parallel

FRAMEWORK="$BUILD_ROOT/build/MediaRemoteAdapter.framework"
TEST_CLIENT="$BUILD_ROOT/build/MediaRemoteAdapterTestClient"
SCRIPT="$SOURCE_DIR/bin/mediaremote-adapter.pl"
LICENSE="$SOURCE_DIR/LICENSE"

test -d "$FRAMEWORK"
test -f "$TEST_CLIENT"
test -f "$SCRIPT"
test -f "$LICENSE"

rm -rf "$VENDOR_DIR/MediaRemoteAdapter.framework"
cp -R "$FRAMEWORK" "$VENDOR_DIR/MediaRemoteAdapter.framework"
cp "$TEST_CLIENT" "$VENDOR_DIR/MediaRemoteAdapterTestClient"
cp "$SCRIPT" "$VENDOR_DIR/mediaremote-adapter.pl"
cp "$LICENSE" "$VENDOR_DIR/LICENSE"
chmod 755 "$VENDOR_DIR/mediaremote-adapter.pl" "$VENDOR_DIR/MediaRemoteAdapterTestClient"

echo "MediaRemote Adapter prepared in Vendor/MediaRemoteAdapter."
