# PICONATIVE — Windows 11 firmware build

This guide covers the Raspberry Pi Pico 2 (RP2350) native USB MIDI host firmware. It does not build the Nano, MidiMuso or original standalone PICOTEST firmware.

## One-time setup

Install Git for Windows and the official Raspberry Pi Pico development tools. See https://github.com/raspberrypi/pico-sdk and https://github.com/raspberrypi/pico-setup-windows. The tested environment uses Windows PowerShell 5.1, Pico SDK 2.3.0, Arm GCC 15.2.1, CMake 4.3.4, Ninja 1.13.2 and Picotool 2.3.0. Python 3.13.17 is useful for optional TRS-80 assembly and serial monitoring. These versions describe the existing test environment, not minimum requirements.

The script expects:

    %USERPROFILE%\.pico-sdk\picorc.ps1
    %USERPROFILE%\.pico-sdk\sdk\2.3.0
    %USERPROFILE%\.pico-sdk\tinyusb-midi

The bundled TinyUSB version in the tested SDK lacks the required MIDI host implementation. Use the external TinyUSB 0.20.0 checkout:

~~~powershell
$TinyUSB = Join-Path $env:USERPROFILE '.pico-sdk\tinyusb-midi'
# Run only if the directory does not already exist:
git clone --branch 0.20.0 --depth 1 https://github.com/hathach/tinyusb.git $TinyUSB
# Verify the checkout:
git -C $TinyUSB describe --tags --always
Test-Path "$TinyUSB\src\class\midi\midi_host.h"
~~~

If PowerShell blocks locally installed scripts, inspect Get-ExecutionPolicy -List. If permitted by your organisation and you trust the scripts, use Set-ExecutionPolicy -Scope CurrentUser RemoteSigned. Do not override organisation-managed policy.

~~~powershell
. "$env:USERPROFILE\.pico-sdk\picorc.ps1"
git --version
cmake --version
ninja --version
arm-none-eabi-gcc --version
~~~

## Clone or synchronise

~~~powershell
# First clone only:
cd D:\Downloads
git clone https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out.git
# Existing checkout:
cd D:\Downloads\TRS-80-Model-III-Simple-Midi-Out
git pull --ff-only origin main
git log -1 --oneline
cd .\Pico2\USB\firmware
~~~

Adapt the checkout path if needed. Commit or stash local changes before pulling if Git reports a conflict.

## Build using the existing PowerShell script

~~~powershell
# Default/recommended initial build:
.\Build-PicoNative.ps1 -Baud 19200
# Alternative baud:
.\Build-PicoNative.ps1 -Baud 9600
~~~

The script loads the Pico tool environment, sets SDK and external TinyUSB paths, configures CMake for pico2 in Release mode, builds with Ninja, checks native command exit codes, then displays the UF2 file and SHA256.

## Clean rebuild (19200)

~~~powershell
Remove-Item .\build-19200 -Recurse -Force -ErrorAction SilentlyContinue
.\Build-PicoNative.ps1 -Baud 19200
Get-Item .\build-19200\PICONATIVE.uf2
Get-FileHash .\build-19200\PICONATIVE.uf2 -Algorithm SHA256
Select-String -Path .\build-19200\CMakeCache.txt -Pattern '^(SERIAL_BAUD|PICO_BOARD|PICO_SDK_PATH|PICO_TINYUSB_PATH):'
~~~

Use build-9600 and -Baud 9600 for a clean 9600 build. The two build directories are independent. A clean build is useful after SDK or firmware changes; it is not required every time.

## Manual equivalent (19200)

~~~powershell
. "$env:USERPROFILE\.pico-sdk\picorc.ps1"
$env:PICO_SDK_PATH = "$env:USERPROFILE\.pico-sdk\sdk\2.3.0"
$env:PICO_TINYUSB_PATH = "$env:USERPROFILE\.pico-sdk\tinyusb-midi"
cmake -S . -B build-19200 -G Ninja -DPICO_BOARD=pico2 -DCMAKE_BUILD_TYPE=Release "-DPICO_SDK_PATH=$env:PICO_SDK_PATH" "-DPICO_TINYUSB_PATH=$env:PICO_TINYUSB_PATH" -DSERIAL_BAUD=19200
if ($LASTEXITCODE -ne 0) { throw 'Configure failed' }
cmake --build build-19200 --parallel
if ($LASTEXITCODE -ne 0) { throw 'Compile failed' }
Get-FileHash .\build-19200\PICONATIVE.uf2
~~~

## Output and flashing

- 19200: firmware/build-19200/PICONATIVE.uf2; select F on PICOUSB.CMD.
- 9600: firmware/build-9600/PICONATIVE.uf2; select D on PICOUSB.CMD.
- UART1 uses GP4 TX / GP5 RX, 8N1, no RTS/CTS. UART0 diagnostics are independently fixed at 115200 baud.
- Disconnect external VBUS power and the OTG adapter before connecting to the PC. Hold BOOTSEL while connecting USB, release when the bootloader drive appears, copy the appropriate UF2, then disconnect the PC before reconnecting OTG and external regulated 5 V. Do not simultaneously power VBUS from the PC and the bench supply.
- Wait for the startup test to finish before running PICOUSB.CMD. The native firmware does not accept raw PICOTEST.CMD or PICORAW.CMD streams.

## Troubleshooting and diagnostics

If CMake cannot locate the SDK, verify the paths above and check the Pico environment script. If MIDI host symbols are missing, verify the external TinyUSB checkout and CMake cache, then clean rebuild. If the script is blocked, review execution policy. Do not flash an old UF2 after a failed build.

For diagnostic output connect an FT232 3.3 V TTL adapter RXD to Pico GP0 (physical pin 1), GND to physical pin 3, leave TXD and power disconnected. The adapter connects to the PC, not the Pico USB host port.

~~~powershell
python -m pip install pyserial
python -m serial.tools.list_ports -v
# Replace COM11 with the actual adapter port:
python -m serial.tools.miniterm COM11 115200 --raw
~~~

Power-cycle and capture startup and playback logs. See [hardware status](../README.md).

## Verified build checkpoint

On 3 December 2026, v0.4.2 built successfully at 19200 baud on Windows 11: 75,264 bytes; reported SHA256 970C0DDE07B38FE68C02412AB0EB4120D8C3F9D8A993CA6A1093C590D30E5A45. Hashes and sizes can change with toolchain, path and source revision. This is a historical reference, not a required checksum for future builds. Startup MIDI output remains intermittent; native song playback is not yet verified.
