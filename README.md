<div align="center">

# ⚡ C2000 C Template

**A minimal bare-metal C project for the TMS320F28379D: driverlib + CMake + TI's debug server, ready to build, flash and debug in VS Code**

![F28379D](https://img.shields.io/badge/C2000-F28379D-CC0000?logo=texasinstruments&logoColor=white)
![C](https://img.shields.io/badge/C-driverlib-A8B9CC?logo=c&logoColor=white)
![CMake](https://img.shields.io/badge/CMake-Ninja-064F8C?logo=cmake&logoColor=white)
![DSLite](https://img.shields.io/badge/DSLite-XDS100v2-2E7D32)
![Dev Container](https://img.shields.io/badge/Dev_Container-Linux_%7C_Windows-2496ED?logo=docker&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-blue)

</div>

---

> [!NOTE]
> **What it is.** A starting point for C2000 firmware in plain C without the Code Composer Studio IDE. The build is CMake + Ninja + TI's `cl2000`; flashing and debugging use the command-line parts of CCS.
>
> **What it does.** The example blinks two LEDs and prints to a serial console. That's enough to prove that the clock, GPIO, UART, flashing and debugging all work, and small enough to delete when you start your own project.
>
> **Where it runs.** In the included dev container on Linux and Windows, or directly on a Linux host. It's the C2000 counterpart of [STM32_C_Template](https://github.com/vim4all/STM32_C_Template) and [ESP32_C_Template](https://github.com/vim4all/ESP32_C_Template).

> [!IMPORTANT]
> **Status.** Building is tested on Linux and in the dev container. Flashing, F5 debugging and the serial console have not been tested on a board yet.

## ✨ What's inside

- ⚙️ **CMake presets** for Debug and Release with a toolchain file for `cl2000`; prints the flash and RAM in use after each build
- 💡 **LED helper module** (`c2000GPIO.c/.h`) with the same API as in the STM32 and ESP32 templates: `my_led_initialize`, `my_led_blink`, `my_led_set`
- 🖨️ **`console_printf`** over SCIA, which the LaunchPad passes to the PC: no USB-UART adapter needed
- 🛠️ **One script per step**: install, build, flash, serial console, debug
- 🐞 **F5 debugging in VS Code**: breakpoints, stepping, call stack, locals and registers. The C28x has no GDB or OpenOCD, so a small debug adapter (`tools/c2000_dap.py`) drives TI's debug server
- 🐳 **Dev container** with the whole toolchain, a non-root user and access to the XDS probe

## 🎯 Target

| Item | Setting |
|---|---|
| MCU | **TMS320F28379D**, CPU1: C28x + FPU + TMU, 512 KB flash |
| Board | [LAUNCHXL-F28379D](https://www.ti.com/tool/LAUNCHXL-F28379D) |
| Clock | 10 MHz crystal → PLL → **200 MHz** |
| LED1 | **GPIO31**, active low |
| LED2 | **GPIO34**, active low |
| Console | **SCIA** GPIO42/43, 115200 8N1 → the XDS100v2's UART (`/dev/ttyUSB0`) |
| Debug | on-board XDS100v2, JTAG |

## 🗺️ How it fits together

```mermaid
flowchart LR
    APP["src/<br/>main, c2000GPIO, console"] --> CM["CMake + cl2000<br/>./run_build.sh"]
    DEV["device/<br/>TI start-up, linker file"] --> CM
    LIB["C2000Ware<br/>driverlib"] --> CM
    CM --> OUT["build/Debug/<br/>C2000_C_Template.out"]
    OUT -- "DSLite + XDS100v2<br/>./run_flash.sh" --> MCU(["F28379D"])
    MCU -- "SCIA → UART<br/>./run_terminal.sh" --> PC(["Serial console"])
    DBG(["VS Code F5"]) -. "c2000-dap → TI debug server<br/>→ JTAG" .-> MCU
```

## 🚀 Quick start

**In the dev container** (Linux or Windows):

1. Plug the board in. On Windows, attach it to WSL first: see [Dev container](#-dev-container-linux-and-windows).
2. Open the folder in VS Code and choose **Reopen in Container**. The first build of the image downloads CCS (1.6 GB).
3. Once: open the Extensions view, find **C2000 debug (this project)** under *Recommended* and click **Install Workspace Extension**. F5 needs it.

| In VS Code | Does |
|---|---|
| **Ctrl+Shift+B** | Build Debug |
| **F5** | Build, flash and stop at `main()` |
| *Tasks: Run Task* | Build Release, Flash Debug/Release, Serial terminal, USB access |

**On a Linux host** (x86-64 Debian/Ubuntu), or in the container's terminal without the first line:

```bash
./install_toolchain.sh      # once: compiler, C2000Ware and CCS into ~/ti
./run_rebuild.sh            # build Debug and flash it
./run_terminal.sh           # serial console (exit: Ctrl-A Ctrl-X)
```

## 🧰 Scripts

| Script | What it does |
|---|---|
| `install_toolchain.sh` | Installs the toolchain into `~/ti` and the probe's udev rules (Linux host) |
| `run_build.sh [Debug\|Release]` | Configures and builds → `build/<type>/C2000_C_Template.{out,hex,map}` |
| `run_flash.sh [type] [ccxml]` | Flashes the existing build with DSLite |
| `run_rebuild.sh [type] [ccxml]` | Build, then flash |
| `run_terminal.sh [port]` | Serial console with `picocom` at 115200 baud (default `/dev/ttyUSB0`) |
| `run_debug.sh [type] [--load] [ccxml]` | Debugger in the terminal: `break`, `run`, `next`, `print`, `where`... |

Tools installed elsewhere: set `CGT_ROOT`, `C2000WARE_ROOT` and `CCS_ROOT`.

## 🐳 Dev container (Linux and Windows)

`.devcontainer/` builds an Ubuntu 22.04 image with `cl2000`, C2000Ware, CMake, Ninja, `picocom` and CCS without its IDE (DSLite and the debug server only).

- **x86-64 only.** TI has no ARM Linux build of these tools.
- **Only compiling?** Set `"target": "build"` in `devcontainer.json`: no CCS download, but no flashing or debugging either.
- **Separate build folders.** The container builds to `build/container-<type>/`, the host to `build/<type>/`. CMake caches absolute paths, so the two must not share one.
- **Non-root user.** The container runs as `dev`. On a Linux host VS Code changes its UID to yours, so `build/` and `.git` stay owned by you.

**Probe access.** The container runs privileged with `/dev/bus/usb` mounted. **Plug the board in before the container starts**; if `/dev/ttyUSB0` is missing, run *Dev Containers: Rebuild/Reopen in Container*. There is no udev in the container, so `tools/usb_access.sh` makes the XDS probe's device files usable by `dev`. It touches only XDS probes and runs before every flash, debug or terminal session.

| Host | What to do |
|---|---|
| 🐧 **Linux** | Nothing extra. |
| 🪟 **Windows** (Docker Desktop, WSL2 backend) | USB has to be passed to WSL with [usbipd-win](https://github.com/dorssel/usbipd-win): see below. |

**Windows, step by step:**

1. Once: `winget install usbipd`.
2. Each session, before opening the container, in PowerShell:
   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\attach_xds.ps1
   ```
   The first run asks for admin rights once. Keep the window open: it re-attaches the probe after a replug (`-Once` attaches a single time and exits).
3. While attached, the probe is gone from Windows (no COM port, no CCS). Close the window and replug to get it back.

> [!WARNING]
> On a Linux host, the first flash or debug session makes TI's debug server build a device database in `~/.ti`, which takes a few minutes. **Don't stop it.** If it's interrupted and later fails with *database disk image is malformed*, delete `~/.ti/ccs2101/0` and start again. The dev container's image already includes this database.

## ⚠️ Coming from STM32 or ESP32

- **The smallest addressable unit is 16 bits.** `char` and `int` are both 16 bits, `sizeof(uint32_t)` is 2, and there is no `uint8_t`. Sizes in the map file are 16-bit words.
- **`double` is 64 bits and slow** (software). Write `1.0f`, `sinf()`.
- **`printf` goes to the debugger**, not to a UART. Use `console_printf`.
- **IntelliSense has no C28x mode.** It works as a 32-bit compiler with TI's headers, so navigation is right, but type sizes shown on hover are not. The build is what counts.

## 🗂️ Project layout

```
src/main.c                application
src/c2000GPIO.c/.h        LED helpers
src/console.c/.h          text console on SCIA
device/                   TI's start-up code and linker file (from C2000Ware)
targetConfigs/            probe + chip description for DSLite and the debugger
cmake/ti-c2000.cmake      toolchain file: compiler and CPU options
CMakeLists.txt            sources, defines, linking: add your files here
CMakePresets.json         Debug / Release presets
run_*.sh                  build, flash, debug, console
.devcontainer/            Docker image + VS Code dev container settings
.vscode/                  tasks, F5 config, IntelliSense
.vscode/extensions/       the small extension behind F5
tools/c2000_dap.py        debug adapter: VS Code <-> TI's debug server
tools/c2000_console.py    the console of run_debug.sh
tools/env.sh              tool locations and the project name for the scripts
tools/attach_xds.ps1      Windows host: pass the probe to the container
tools/usb_access.sh       dev container: let the non-root user open the probe
```

<details>
<summary><b>🔁 Starting your own project / another board</b></summary>

**Renaming.** Replace `C2000_C_Template` in `CMakeLists.txt`, `tools/env.sh` and `.vscode/launch.json`.

**Your own F2837xD board.** Remove `_LAUNCHXL_F28379D` in `CMakeLists.txt` (and `.vscode/c_cpp_properties.json`) and set the crystal, PLL and pins in `device/device.h`. For another probe, put its `.ccxml` in `targetConfigs/`, and set it in `tools/env.sh` and `.vscode/launch.json`.

**Another C2000 family.** Replace the files in `device/` with that family's from C2000Ware (`device_support/<family>/common`), and `f2837xd` in `CMakeLists.txt`, `Dockerfile` and `install_toolchain.sh`. Adapt the CPU options in `cmake/ti-c2000.cmake`.

</details>

## 🔗 Related

- [STM32_C_Template](https://github.com/vim4all/STM32_C_Template): the same idea for the STM32G431 with CubeMX, CMake and OpenOCD
- [ESP32_C_Template](https://github.com/vim4all/ESP32_C_Template): the same idea for the ESP32-S3 with ESP-IDF

## 📄 License

[MIT](LICENSE). The files in `device/` and `targetConfigs/` are Texas Instruments', from C2000Ware, under the BSD-3-Clause license; the changes to the linker file are marked in it.
