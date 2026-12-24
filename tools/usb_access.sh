#!/usr/bin/env bash
#
# Dev container only: let the non-root container user open the XDS probe (USB
# node for TI's debug server, plus its UART). There is no udev in the
# container, so these nodes can be root-only: always on a Windows host (WSL2
# VM), and on a Linux host without TI's udev rules.
#
# Only XDS probes that are not already accessible are touched. On a Linux host
# /dev/bus/usb is the host's own, so the change is visible there too, until
# the probe is replugged.
#
# Called by run_flash/run_debug/run_terminal, the debug adapter and
# postStartCommand. Does nothing outside the container.

[[ "${C2000_DEVCONTAINER:-}" == 1 ]] || exit 0
command -v sudo >/dev/null || exit 0

# XDS100v2, XDS100v3, XDS110 (VID:PID)
XDS_IDS=" 0403:a6d0 0403:a6d1 0451:bef3 "
nodes=()

for dev in /sys/bus/usb/devices/*; do
    [[ -f "$dev/idVendor" ]] || continue
    [[ "$XDS_IDS" == *" $(<"$dev/idVendor"):$(<"$dev/idProduct") "* ]] || continue
    node=$(printf '/dev/bus/usb/%03d/%03d' "$(<"$dev/busnum")" "$(<"$dev/devnum")")
    [[ -e "$node" && ! -w "$node" ]] && nodes+=("$node")
    # Its serial port(s): ttyUSB* (FTDI) or tty/ttyACM* (CDC-ACM).
    for tty in "$dev"/*/tty/tty* "$dev"/*/tty?*; do
        name=${tty##*/}
        [[ "$name" == tty?* && -e "/dev/$name" && ! -w "/dev/$name" ]] && nodes+=("/dev/$name")
    done
done

((${#nodes[@]})) && sudo -n chmod a+rw "${nodes[@]}" 2>/dev/null
exit 0
