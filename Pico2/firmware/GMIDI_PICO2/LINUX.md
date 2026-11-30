# Ubuntu / Debian — Pico 2 firmware build

This guide covers a native Linux installation (Ubuntu 24.04 LTS, Debian 12/13), Raspberry Pi OS with equivalent packages, and Ubuntu or Debian under Windows 11 WSL2. The reference build is Ubuntu 24.04 x86-64, Pico SDK 2.2.0 and Arm GNU bare-metal GCC targeting RP2350 Cortex-M33. Debian and other distributions are supported setup paths, not independently verified builds. No Arduino IDE, attached Pico, or root privileges for compilation are required.

## 1. Install build tools

In a Linux terminal:
```bash
sudo apt update
sudo apt install -y git build-essential cmake ninja-build python3 pkg-config \
  gcc-arm-none-eabi libnewlib-arm-none-eabi \
  libstdc++-arm-none-eabi-newlib libusb-1.0-0-dev
```

| Package | Purpose |
|---|---|
| git | Clone the project, SDK and dependencies |
| build-essential | Native GCC/G++ and make for host tools |
| cmake, ninja-build | Configure and compile four firmware targets |
| gcc-arm-none-eabi | Arm embedded C/C++ compiler |
| libnewlib-arm-none-eabi, libstdc++-arm-none-eabi-newlib | Embedded C/C++ libraries |
| python3 | Build helpers and UF2 verification |
| pkg-config, libusb-1.0-0-dev | Host picotool dependencies |

Check installations:
```bash
git --version
cmake --version
ninja --version
arm-none-eabi-gcc --version
arm-none-eabi-g++ --version
```
Use the Arm compiler, not Linux host GCC or a RISC-V toolchain. If an older distribution's compiler cannot target Cortex-M33, install an appropriate [Arm GNU Toolchain](https://developer.arm.com/downloads/-/arm-gnu-toolchain-downloads) for your host architecture and put its bin directory first on PATH. Do not mix incompatible compiler/library installations.

## 2. Install the pinned SDK and project

```bash
mkdir -p ~/pico-projects
cd ~/pico-projects
git clone --branch 2.2.0 --recurse-submodules https://github.com/raspberrypi/pico-sdk.git
git clone https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out.git
export PICO_SDK_PATH="$HOME/pico-projects/pico-sdk"
cd ~/pico-projects/TRS-80-Model-III-Simple-Midi-Out/player/gmidi/firmware/GMIDI_PICO2
```

Run the clone commands only for new checkouts. For an existing project use git pull --ff-only if the working tree is clean. For an existing SDK checkout verify the version and initialise submodules:
```bash
git -C "$PICO_SDK_PATH" describe --tags --always
git -C "$PICO_SDK_PATH" submodule update --init --recursive
```
The reference SDK is 2.2.0; other SDK versions may differ. The SDK can obtain/build matching picotool during initial configuration, so first configure needs network access. If using an installed picotool instead, point CMake's picotool_DIR to the matching package configuration directory. Keep the SDK and project in the Linux filesystem for WSL2.

## 3. Build

Recommended wrapper (no chmod required):
```bash
bash build-linux.sh "$PICO_SDK_PATH"
```
It builds all four profiles into build-linux, checks basic UF2 structure and writes SHA256SUMS.txt. Set JOBS=4 to change parallelism, or BUILD_DIR to choose another generated directory.

Equivalent manual commands:
```bash
cmake -S . -B build-linux -G Ninja \
  -DPICO_BOARD=pico2 \
  -DPICO_SDK_PATH="$PICO_SDK_PATH" \
  -DCMAKE_BUILD_TYPE=Release
cmake --build build-linux --parallel 2
ls -lh build-linux/*.uf2
(cd build-linux && sha256sum *.uf2 > SHA256SUMS.txt)
```

To compile only the recommended native 9600 target after configuration:
```bash
cmake --build build-linux --target picomidi_native_9600 --parallel 2
```

For subsequent terminal sessions export PICO_SDK_PATH again or pass the SDK directory directly to the wrapper. To change toolchains or SDK versions, configure a fresh build directory; do not reuse an incompatible CMake cache.

## 4. Select and flash the firmware

| UF2 | TRS-80 executable |
|---|---|
| picomidi_native_9600.uf2 | PICOFILE.CMD v2.1, 9600 (recommended first test) |
| picomidi_native_19200.uf2 | PICOFILE.CMD v2.1, 19200 |
| gmidi_pico2_9600.uf2 | PICOMIDI.CMD burst or GMIDI.CMD legacy, 9600 |
| gmidi_pico2_19200.uf2 | PICOMIDI.CMD burst or GMIDI.CMD legacy, 19200 |

Disconnect USB, hold BOOTSEL, reconnect USB and release when the RP2350 removable volume appears. On a Linux desktop open that volume in the file manager and copy **one** matching UF2. The Pico reboots automatically. On a headless system, identify and mount the correct removable volume using lsblk and your system's normal removable-media procedure; never assume a fixed /dev/sdX device. In WSL2 use explorer.exe . from the firmware directory and copy the UF2 to the Windows-mounted RP2350 volume; no USB passthrough is necessary. Verify wiring before connecting serial/MIDI equipment.

## 5. Optional regression tests and Z80 build

From the firmware directory:
```bash
g++ -std=c++17 -O2 -Wall -Wextra test_engine.cpp -o engine-test
./engine-test
g++ -std=c++17 -O2 -Wall -Wextra test_native.cpp -o test-native
./test-native
```
For Z80 rebuilds only, install Node.js in addition to Python:
```bash
sudo apt install -y nodejs
cd ../..
python3 build.py
python3 build_pico.py
python3 build.py PICOMIDI
python3 build.py PICOFILE
node test_gmidi.js
node test_pico.js
node test_picofile.js
```
These tests are software simulations, not hardware measurements.

## Troubleshooting

| Problem | Remedy |
|---|---|
| SDK import missing | Set PICO_SDK_PATH to SDK root, not a subfolder |
| SDK submodules missing | git -C "$PICO_SDK_PATH" submodule update --init --recursive |
| Compiler cannot target Cortex-M33 | Use compatible Arm bare-metal toolchain |
| picotool configuration/build fails | Check network, pkg-config, libusb development package and host C/C++ compiler; use matching prebuilt picotool package if necessary |
| Old cache or wrong board | Fresh build directory; PICO_BOARD=pico2 |
| Out of memory during compilation | JOBS=1 bash build-linux.sh "$PICO_SDK_PATH" |
| BOOTSEL device missing | Data-capable USB cable; hold BOOTSEL when connecting |
| Serial timeout | Match firmware baud, check CTS polarity and GP0/GP1/GP3 wiring |

The PICOFILE v2.1 [Ubuntu 24.04 CI build](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46269837541) completed successfully: all four RP2350 firmware profiles compiled, passed UF2 structural checks and were packaged with both Pico CMD files and SHA-256 checksums. All Z80 rebuild, regression and desktop firmware tests passed. [Download the v2.1 build package](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46269837541/artifacts/15313383916) (GitHub sign-in may be required). Physical playback and CTS polarity remain unverified. Native Windows and Debian-specific builds have not been independently run.

References: [Pico C/C++ SDK documentation](https://www.raspberrypi.com/documentation/microcontrollers/c_sdk.html), [SDK 2.2.0](https://github.com/raspberrypi/pico-sdk/tree/2.2.0), [picotool build instructions](https://github.com/raspberrypi/picotool/blob/master/BUILDING.md), [Windows 11 guide](WINDOWS11.md).
