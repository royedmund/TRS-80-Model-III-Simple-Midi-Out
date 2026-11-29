# Windows 11 — Pico 2 firmware build

Target is Raspberry Pi Pico 2 (RP2350 Arm), SDK 2.2.0, C++17. No Arduino IDE required.

## Native Windows: official VS Code extension

1. Install [VS Code](https://code.visualstudio.com/download) and [Git for Windows](https://git-scm.com/download/win).
2. In VS Code Extensions (Ctrl+Shift+X), install [Raspberry Pi Pico](https://marketplace.visualstudio.com/items?itemName=raspberry-pi.raspberry-pi-pico), publisher Raspberry Pi. It manages the SDK, Arm GNU toolchain, CMake, Ninja and picotool.
3. In PowerShell: `git clone https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out.git`. Open the project's `player/gmidi/firmware/GMIDI_PICO2` folder, not the repo root.
4. Use the extension's Import Project action if needed; select Pico 2, Arm and SDK 2.2.0. Let it install tools. Inspect any proposed CMake edits to preserve the four targets. Use its Compile command/status bar. Look for the four UF2s in the generated build folder. No Pico connection required for compilation.

For command-line builds use the extension-managed tool environment if available, or add actual installed CMake, Ninja, Git and Arm compiler bin directories to PATH. SDK typically lives under `%USERPROFILE%\.pico-sdk\sdk\2.2.0`. Exact paths vary with installation. Use [official prebuilt picotool](https://github.com/raspberrypi/pico-sdk-tools/releases) if needed; picotool_DIR points to its CMake package config folder. Otherwise the SDK may download and build picotool, requiring a Windows host compiler. The extension avoids manual setup.

Check PowerShell:
```powershell
git --version
cmake --version
ninja --version
arm-none-eabi-gcc --version
arm-none-eabi-g++ --version
```

From the firmware directory:
```powershell
$env:PICO_SDK_PATH = "$HOME\.pico-sdk\sdk\2.2.0"
.\build-windows.ps1 -SdkPath $env:PICO_SDK_PATH
```
Supply actual -ToolchainPath and -PicotoolDir if needed. If the reviewed script is blocked, set `Set-ExecutionPolicy -Scope Process RemoteSigned` (only current process). Output build-win; script checks exit codes, all output names, UF2 block alignment and prints SHA256. Fresh build directory needed if switching SDK or compiler.

## WSL2 alternative (matches Linux CI toolchain)

From administrator PowerShell:
```powershell
wsl --install -d Ubuntu-24.04
```
Restart if required; open Ubuntu and create the Linux user. Run in Ubuntu:
```sh
sudo apt update
sudo apt install -y git build-essential cmake ninja-build python3 \
  gcc-arm-none-eabi libnewlib-arm-none-eabi \
  libstdc++-arm-none-eabi-newlib libusb-1.0-0-dev
mkdir -p ~/pico-projects
cd ~/pico-projects
git clone --branch 2.2.0 --recurse-submodules https://github.com/raspberrypi/pico-sdk.git
export PICO_SDK_PATH="$PWD/pico-sdk"
git clone https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out.git
cd TRS-80-Model-III-Simple-Midi-Out/player/gmidi/firmware/GMIDI_PICO2
cmake -S . -B build -G Ninja -DPICO_BOARD=pico2 -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel 2
ls -lh build/*.uf2
sha256sum build/*.uf2
explorer.exe .
```
Use Linux filesystem for builds. Explorer opens the firmware directory; copy UF2 from build to Windows Downloads. No USB passthrough needed. Set PICO_SDK_PATH again in later Ubuntu sessions to `$HOME/pico-projects/pico-sdk`. First build requires Internet for SDK submodules and possibly picotool.

## Flash the matching firmware

| UF2 | Player |
|---|---|
| picomidi_native_9600.uf2 | PICOFILE v2.0/v2.1, 9600 (start here) |
| picomidi_native_19200.uf2 | PICOFILE v2.0/v2.1, 19200 |
| gmidi_pico2_9600.uf2 | PICOMIDI burst / GMIDI legacy, 9600 |
| gmidi_pico2_19200.uf2 | PICOMIDI burst / GMIDI legacy, 19200 |

Disconnect USB. Hold BOOTSEL while reconnecting. Release when RP2350 drive appears. Copy one matching UF2; board reboots. Verify wiring before connecting serial or MIDI hardware. Use the native-file firmware with PICOFILE, not burst firmware.

## Troubleshooting

| Problem | Remedy |
|---|---|
| SDK not found | Correct root containing external/pico_sdk_import.cmake; git submodule update --init --recursive |
| Compiler missing | Arm bare-metal GCC, not Windows GCC or RISC-V; PATH and PICO_TOOLCHAIN_PATH |
| Ninja missing | Install Ninja or use extension's tools |
| picotool build fails | Matching prebuilt CMake package or WSL2; network needed first build |
| Wrong board or cache | Fresh generated build directory, PICO_BOARD=pico2 |
| BOOTSEL drive missing | USB data cable, hold BOOTSEL during connection |
| Serial timeout | Match baud, verify GP0/GP1/GP3 connections, common ground and CTS polarity (P toggles) |

References: [official Pico extension](https://github.com/raspberrypi/pico-vscode), [SDK](https://github.com/raspberrypi/pico-sdk), [picotool build notes](https://github.com/raspberrypi/picotool/blob/master/BUILDING.md), [WSL2 Pico setup](https://github.com/raspberrypi/pico-setup). Windows instructions and script have not been executed locally; Linux cross-build is covered by Actions. Physical hardware testing remains pending.
