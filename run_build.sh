#!/usr/bin/env bash
#
# Configure and build the firmware.
# Usage: ./run_build.sh [Debug|Release]
# Default: Debug (unoptimized, matches ./run_debug.sh and F5).

set -euo pipefail
cd "$(dirname "$0")"
source tools/env.sh

BUILD_TYPE="${1:-Debug}"
check_build_type "$BUILD_TYPE"
DIR="$(build_dir "$BUILD_TYPE")"

if [[ ! -x "$CGT_ROOT/bin/cl2000" ]]; then
    echo "Error: no cl2000 in $CGT_ROOT — run ./install_toolchain.sh or use the dev container"
    exit 1
fi

echo "==> Configuring ($BUILD_TYPE)..."
cmake --preset "$BUILD_TYPE" >/dev/null

echo "==> Building ($BUILD_TYPE)..."
if ! cmake --build --preset "$BUILD_TYPE"; then
    echo ""
    echo "❌ Build FAILED."
    exit 1
fi

# Memory in use, from the linker map (sizes in 16-bit words)
echo ""
awk '/^MEMORY CONFIGURATION/ {on=1} /^SECTION ALLOCATION MAP/ {exit}
     on && $1 ~ /^(FLASH|RAM|BEGIN)/ && $4 !~ /^0+$/ {
         if (!n++) printf "%-10s %8s %8s   (hex, 16-bit words)\n", "region", "used", "size"
         printf "%-10s %8s %8s\n", $1, substr($4, 3), substr($3, 3)
     }' "$DIR/$PROJECT.map"

echo ""
echo "✅ Build successful: $DIR/$PROJECT.out"
