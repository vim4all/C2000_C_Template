#!/usr/bin/env bash
#
# Open an interactive terminal to the firmware's console (SCIA). On the
# LaunchPad it reaches the PC through the XDS100v2's UART, so no extra adapter
# is needed.
# Usage: ./run_terminal.sh [port]
# Default port: /dev/ttyUSB0. With an XDS110 probe it is /dev/ttyACM0.
#
# Exit picocom with Ctrl-A Ctrl-X.

set -euo pipefail
cd "$(dirname "$0")"

PORT="${1:-/dev/ttyUSB0}"
BAUD=115200

# Dev container: give the container user access to the probe/port.
tools/usb_access.sh

if [[ ! -e "$PORT" ]]; then
    echo "Error: $PORT not found — is the board plugged in? Ports: $(ls /dev/ttyUSB* /dev/ttyACM* 2>/dev/null | xargs)"
    exit 1
fi

echo "==> Connecting to $PORT at ${BAUD} baud (Ctrl-A Ctrl-X to exit)..."
picocom -b "$BAUD" "$PORT"
