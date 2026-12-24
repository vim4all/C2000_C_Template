# C2000 (C28x) toolchain. x86-64 only: TI ships no ARM Linux build of it.
#
#   build  TI C2000 compiler + C2000Ware + CMake/Ninja: enough to compile
#   full   build + the debug-server part of Code Composer Studio: flash, debug
#
# "full" downloads CCS once (1.6 GB). To compile only, set
# "target": "build" under "build" in devcontainer.json.

FROM ubuntu:22.04 AS build

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        cmake ninja-build python3 \
        curl unzip git ca-certificates sudo \
        picocom usbutils libusb-0.1-4 libusb-1.0-0 \
    && rm -rf /var/lib/apt/lists/*

# TI C2000 compiler (cl2000)
ARG CGT_VER=22.6.1.LTS
ARG CGT_SHA256=87e7b1765c83ec18f72d94c354c13c8c77ac22769451452616220a251fab33da
RUN curl -fsSL -o /tmp/cgt.bin "https://dr-download.ti.com/software-development/ide-configuration-compiler-or-debugger/MD-xqxJ05PLfM/${CGT_VER}/ti_cgt_c2000_${CGT_VER}_linux-x64_installer.bin" \
    && echo "$CGT_SHA256  /tmp/cgt.bin" | sha256sum -c - \
    && chmod +x /tmp/cgt.bin \
    && /tmp/cgt.bin --mode unattended --prefix /opt/ti \
    && rm /tmp/cgt.bin

# C2000Ware from TI's public git, F2837xD driverlib and device support only
ARG C2000WARE_TAG=REL_C2000Ware_v26.02.00.00.LTS
RUN git clone -q --depth 1 --branch "$C2000WARE_TAG" --filter=blob:none --sparse \
        https://github.com/TexasInstruments/c2000ware-core-sdk /opt/ti/c2000ware \
    && git -C /opt/ti/c2000ware sparse-checkout set \
        driverlib/f2837xd/driverlib device_support/f2837xd/common device_support/f2837xd/headers \
    && rm -rf /opt/ti/c2000ware/.git

ENV CGT_ROOT=/opt/ti/ti-cgt-c2000_22.6.1.LTS \
    C2000WARE_ROOT=/opt/ti/c2000ware \
    CCS_ROOT=/opt/ti/ccs2101/ccs

# Non-root user. On a Linux host VS Code changes its UID/GID to the host
# user's, so files written into the bind-mounted project (build/, .git) stay
# owned by you. Passwordless sudo is only for tools/usb_access.sh.
ARG USERNAME=dev
RUN useradd -m -s /bin/bash -u 1000 -G dialout,plugdev "$USERNAME" \
    && echo "$USERNAME ALL=(root) NOPASSWD:ALL" > /etc/sudoers.d/$USERNAME \
    && chmod 0440 /etc/sudoers.d/$USERNAME
USER $USERNAME


# Installed in its own stage: only the trimmed result reaches the final image.
# As a normal user: run as root, CCS's Blackhawk driver installer fails here.
FROM build AS ccs
USER root
RUN chown dev /opt/ti
USER dev
ARG CCS_VER=21.0.1.00010
ARG CCS_SHA256=3d3f38e5eb62bead98dc73d470dd3e3aed67b599b707fd1b95ccc2d027d4bfb2
RUN curl -fsSL -o /tmp/ccs.zip "https://dr-download.ti.com/software-development/ide-configuration-compiler-or-debugger/MD-J1VdearkvK/21.0.1/CCS_${CCS_VER}_linux.zip" \
    && echo "$CCS_SHA256  /tmp/ccs.zip" | sha256sum -c - \
    && unzip -q /tmp/ccs.zip -d /tmp/ccs && rm /tmp/ccs.zip \
    && "/tmp/ccs/CCS_${CCS_VER}_linux/ccs_setup_${CCS_VER}.run" \
        --mode unattended --enable-components PF_C28 --prefix /opt/ti/ccs2101 \
    && rm -rf /tmp/ccs \
    && cd /opt/ti/ccs2101/ccs \
    # the IDE, its bundled compilers and docs: not used by DSLite or scripting
    && rm -rf theia tirex4 eclipse doc tools/compiler


FROM build AS full
COPY --from=ccs /opt/ti/ccs2101 /opt/ti/ccs2101

# The debug server's first start builds a device database in ~/.ti (minutes,
# and killing it halfway corrupts the database). Do it here, without a target.
RUN printf '%s\n' \
        'import sys' \
        'from scripting import initScripting' \
        'ds = initScripting(suppressMessages=True, timeout=0)' \
        'ds.configure(sys.argv[1])' \
        'ds.shutdown()' > /tmp/warmup.py \
    && "$CCS_ROOT/scripting/python/run.sh" /tmp/warmup.py \
        "$C2000WARE_ROOT/device_support/f2837xd/common/targetConfigs/TMS320F28379D.ccxml" \
    && rm /tmp/warmup.py \
    && test -s ~/.ti/ccs2101/0/0/targetdb.dat
