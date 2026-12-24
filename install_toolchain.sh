#!/usr/bin/env bash
#
# One-shot install of the build/flash/debug toolchain on a Linux host (x86-64
# Debian/Ubuntu), into ~/ti. Not needed with the dev container.
#   - TI C2000 compiler 22.6.1.LTS
#   - C2000Ware 26.02 from TI's git (driverlib + device support, F2837xD only)
#   - Code Composer Studio 21.0.1, C28 component: DSLite (./run_flash.sh) and
#     the debug server (./run_debug.sh, F5). 1.6 GB download, 6 GB installed
#   - udev rules for the XDS probes (sudo)
# Steps already done are skipped.
#
# Usage: ./install_toolchain.sh

set -euo pipefail
cd "$(dirname "$0")"

# ── colours ──────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
info() { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}  $*"; }
err()  { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

# ── checks ───────────────────────────────────────────────────────────────────
[ "$(id -u)" -eq 0 ] && err "Do not run as root. Run as your normal user."
[ "$(uname -m)" = x86_64 ] || err "TI has these tools for x86-64 Linux only."

TI="$HOME/ti"
CGT_DIR="$TI/ti-cgt-c2000_22.6.1.LTS"
C2KW_DIR="$TI/C2000Ware_26_02_00_00"
CCS_DIR="$TI/ccs2101"
TI_DL=https://dr-download.ti.com/software-development/ide-configuration-compiler-or-debugger
CGT_URL=$TI_DL/MD-xqxJ05PLfM/22.6.1.LTS/ti_cgt_c2000_22.6.1.LTS_linux-x64_installer.bin
CGT_SHA256=87e7b1765c83ec18f72d94c354c13c8c77ac22769451452616220a251fab33da
CCS_VER=21.0.1.00010
CCS_URL=$TI_DL/MD-J1VdearkvK/21.0.1/CCS_${CCS_VER}_linux.zip
CCS_SHA256=3d3f38e5eb62bead98dc73d470dd3e3aed67b599b707fd1b95ccc2d027d4bfb2

mkdir -p "$TI"
TMP="$(mktemp -d "$TI/install.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

fetch() {   # url, sha256, file
    curl -fL -o "$3" "$1"
    echo "$2  $3" | sha256sum -c - >/dev/null || err "Checksum mismatch: $1"
}

# ── apt packages ─────────────────────────────────────────────────────────────
info "Installing apt prerequisites..."
sudo apt-get update -qq
sudo apt-get install -y cmake ninja-build python3 curl unzip git picocom \
    libusb-0.1-4 libusb-1.0-0

# ── compiler ─────────────────────────────────────────────────────────────────
if [ -x "$CGT_DIR/bin/cl2000" ]; then
    warn "Compiler already in $CGT_DIR"
else
    info "Installing the C2000 compiler..."
    fetch "$CGT_URL" "$CGT_SHA256" "$TMP/cgt.bin"
    chmod +x "$TMP/cgt.bin"
    "$TMP/cgt.bin" --mode unattended --prefix "$TI"
fi

# ── C2000Ware ────────────────────────────────────────────────────────────────
if [ -d "$C2KW_DIR/driverlib/f2837xd/driverlib" ]; then
    warn "C2000Ware already in $C2KW_DIR"
else
    info "Fetching C2000Ware (F2837xD only)..."
    git clone --depth 1 --branch REL_C2000Ware_v26.02.00.00.LTS --filter=blob:none --sparse \
        https://github.com/TexasInstruments/c2000ware-core-sdk "$C2KW_DIR"
    git -C "$C2KW_DIR" sparse-checkout set driverlib/f2837xd/driverlib \
        device_support/f2837xd/common device_support/f2837xd/headers
fi

# ── Code Composer Studio: DSLite + debug server ──────────────────────────────
if [ -x "$CCS_DIR/ccs/ccs_base/DebugServer/bin/DSLite" ]; then
    warn "CCS already in $CCS_DIR"
else
    info "Downloading CCS $CCS_VER (1.6 GB)..."
    fetch "$CCS_URL" "$CCS_SHA256" "$TMP/ccs.zip"
    unzip -q "$TMP/ccs.zip" -d "$TMP/ccs"
    info "Installing CCS (C28 component only)..."
    "$TMP/ccs/CCS_${CCS_VER}_linux/ccs_setup_${CCS_VER}.run" \
        --mode unattended --enable-components PF_C28 --prefix "$CCS_DIR"
fi

# ── probe / serial access ────────────────────────────────────────────────────
if [ -f /etc/udev/rules.d/71-ti-permissions.rules ]; then
    warn "TI udev rules already installed."
else
    info "Installing TI's udev rules for the XDS probes..."
    sudo "$CCS_DIR/ccs/install_scripts/install_drivers.sh"
    sudo udevadm control --reload-rules && sudo udevadm trigger
fi
for grp in plugdev dialout; do
    if groups "$USER" | grep -qw "$grp"; then
        warn "User $USER already in $grp group."
    else
        info "Adding $USER to $grp group (re-login required to take effect)..."
        sudo usermod -aG "$grp" "$USER"
    fi
done

# ── done ─────────────────────────────────────────────────────────────────────
echo ""
info "Installation complete."
echo ""
"$CGT_DIR/bin/cl2000" --compiler_revision
echo ""
echo "  To build this project:           ./run_build.sh"
echo "  To build and flash it:           ./run_rebuild.sh"
echo "  To see its console:              ./run_terminal.sh"
echo "  To debug it in a terminal:       ./run_debug.sh"
echo ""
warn "If you were just added to 'plugdev'/'dialout', log out and back in before flashing."
