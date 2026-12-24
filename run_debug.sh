#!/usr/bin/env bash
#
# Terminal debugger: a small console on TI's debug server (GDB and OpenOCD
# don't support the C28x). In VS Code use F5 instead.
# Usage: ./run_debug.sh [Debug|Release] [--load] [ccxml]
#   --load   flash the build first (default: load symbols only)
# Commands: break run next step finish print reg where delete reset; help lists
# them, Ctrl-D exits and leaves the target running.

set -euo pipefail
cd "$(dirname "$0")"
source tools/env.sh

BUILD_TYPE=Debug; MODE=symbols; CCXML="$CCXML_DEFAULT"
for a in "$@"; do
    case $a in
        Debug|Release) BUILD_TYPE=$a ;;
        --load)        MODE=load ;;
        *.ccxml)       CCXML=$a ;;
        *)             echo "Usage: $0 [Debug|Release] [--load] [ccxml]"; exit 2 ;;
    esac
done
OUT="$(build_dir "$BUILD_TYPE")/$PROJECT.out"

if [[ ! -f "$OUT" ]]; then
    echo "Error: $OUT not found — run ./run_build.sh $BUILD_TYPE first"
    exit 1
fi
if [[ ! -x "$CCS_ROOT/scripting/python/run.sh" ]]; then
    echo "Error: no CCS in $CCS_ROOT — run ./install_toolchain.sh or use the dev container"
    exit 1
fi

# Dev container: give the container user access to the probe/port.
tools/usb_access.sh

echo "==> Connecting to C28xx_CPU1 (the first time ever takes a few minutes: do not stop it)..."
"$CCS_ROOT/scripting/python/run.sh" "$PWD/tools/c2000_console.py" \
    "$(readlink -f "$OUT")" "$(readlink -f "$CCXML")" "$MODE"
