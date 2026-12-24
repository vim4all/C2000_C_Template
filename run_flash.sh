#!/usr/bin/env bash
#
# Flash the board over JTAG with TI's DSLite, then reset and run. Only the
# sectors the program uses are erased.
# Usage: ./run_flash.sh [Debug|Release] [ccxml]
# Default build type: Debug. Default probe: the LaunchPad's XDS100v2; for
# another probe or chip pass its target configuration (.ccxml) as $2.

set -euo pipefail
cd "$(dirname "$0")"
source tools/env.sh

BUILD_TYPE="${1:-Debug}"
check_build_type "$BUILD_TYPE"
CCXML="${2:-$CCXML_DEFAULT}"
OUT="$(build_dir "$BUILD_TYPE")/$PROJECT.out"
DSLITE="$CCS_ROOT/ccs_base/DebugServer/bin/DSLite"

if [[ ! -f "$OUT" ]]; then
    echo "Error: $OUT not found — run ./run_build.sh $BUILD_TYPE first"
    exit 1
fi
if [[ ! -x "$DSLITE" ]]; then
    echo "Error: $DSLITE not found — run ./install_toolchain.sh or use the dev container"
    exit 1
fi

# Dev container: give the container user access to the probe/port.
tools/usb_access.sh

echo "==> Flashing $OUT via DSLite ($CCXML)..."
if ! "$DSLITE" flash --config="$(readlink -f "$CCXML")" --core=0 \
        --setting "FlashEraseSelection=Necessary Sectors Only (for Program Load)" \
        --flash --verify --run --timeout=600 "$(readlink -f "$OUT")"; then
    echo ""
    echo "❌ Flash FAILED. Is the probe there? lsusb | grep -iE '0403:a6d|0451:bef'"
    exit 1
fi

echo ""
echo "✅ Flash complete."
