#!/usr/bin/env bash
#
# Rebuild the project and flash the board.
# Usage: ./run_rebuild.sh [Debug|Release] [ccxml]
# Default build type: Debug. Default probe: the LaunchPad's XDS100v2.

set -euo pipefail
cd "$(dirname "$0")"

BUILD_TYPE="${1:-Debug}"

./run_build.sh "$BUILD_TYPE"
echo ""
./run_flash.sh "$BUILD_TYPE" "${@:2}"
