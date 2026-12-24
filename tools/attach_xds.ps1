# Windows host only: share the XDS probe with WSL2 / Docker Desktop so the dev
# container can flash, debug and open its UART.
#
# Needs usbipd-win once:  winget install usbipd
# Run in PowerShell BEFORE opening the dev container:
#     powershell -ExecutionPolicy Bypass -File tools\attach_xds.ps1
# The first run asks for admin rights once ("usbipd bind").
# By default it stays running and re-attaches the probe after a replug;
# pass -Once to attach a single time and exit.
#
# While attached, the XDS probe is gone from Windows (no COMx, no
# Code Composer Studio): close this window and replug to give it back.

param([switch]$Once)
$ErrorActionPreference = 'Stop'

if (-not (Get-Command usbipd -ErrorAction SilentlyContinue)) {
    throw "usbipd not found. Install it with: winget install usbipd"
}

# XDS100v2 (LaunchPad), XDS100v3, XDS110 (VID:PID)
$xdsIds = '0403:a6d0', '0403:a6d1', '0451:bef3'

$line = usbipd list | Where-Object {
    $l = $_; $xdsIds | Where-Object { $l -match "^\S+\s+$_" }
} | Select-Object -First 1
if (-not $line) { throw "No XDS probe found. Plug it in and check: usbipd list" }

$busid = ($line -split '\s+')[0]
Write-Host "XDS probe on bus id $busid"

if ($line -match 'Not shared') {
    Write-Host "Sharing it with WSL (admin prompt, needed once)..."
    Start-Process usbipd -Verb RunAs -Wait -ArgumentList 'bind', '--busid', $busid
}

if ($Once) {
    usbipd attach --wsl --busid $busid
    Write-Host "Attached. Now open the dev container."
} else {
    Write-Host "Attaching; keep this window open (re-attaches after replug). Ctrl-C to stop."
    usbipd attach --wsl --busid $busid --auto-attach
}
