# Pico 2 MIDI OUT firmware — native and burst

Native C++17 / official Pico SDK 2.2.0, RP2350 Pico 2 non-W. Native file mode is the primary development target. The original Nano firmware remains unchanged.

## Firmware profiles

| Target UF2 | Matching executable | Protocol |
| --- | --- | --- |
| picomidi_native_9600.uf2 | PICOFILE.CMD | Native upload, 9600 |
| picomidi_native_19200.uf2 | PICOFILE.CMD | Native upload, 19200 |
| gmidi_pico2_9600.uf2 | PICOMIDI.CMD / GMIDI.CMD | Burst v1.2, 9600 |
| gmidi_pico2_19200.uf2 | PICOMIDI.CMD / GMIDI.CMD | Burst v1.2, 19200 |

[Native-file operation](../../PICOFILE.md) · [Burst operation](../../PICOMIDI.md). No autobaud or protocol autodetection.

## Hardware

Use the [current bidirectional breadboard layout and exact connection table](../../../../hardware/pico2-bidirectional.md) and [BOM](../../../../hardware/pico2-bom.csv). UART0 GP1 RX, GP0 TX (native replies); GP3 software RTS active low to MAX3232 T1IN; UART1 GP4 MIDI TX at 31250 baud. GP2 optional host RTS is reserved. Both firmware variants use GP3 for flow control. MAX3232 is powered at 3.3 V, AHCT125 at USB 5 V. Separate voltage rails, common signal ground, two 10k pull-ups and 100nF driver decoupling. Never connect 5 V or RS-232 signals directly to Pico GPIO.

## Native engine

`native.cpp`, `smf.hpp`, `upload.hpp`: 256 KiB SMF arena, CRC-16 stop-and-wait, 64 tracks, tempo-aware rational microsecond timing and MIDI Clock. 4096-byte RX ring; pause at 3072 bytes and resume at 1024. The host polls for status; no unsolicited replies. Complete upload before playback. Three-second host heartbeat watchdog. No dynamic allocation or software UART in playback.

## Burst engine v1.2

`main.cpp`, `engine.hpp`, `flow.hpp`: 4096-byte RX ring (4095 usable), 16384-byte playback FIFO, original raw/legacy/framed protocol plus F4 compressed empty groups. Default framed lead 80 ms, legacy 160 ms. GP3 pauses when RX reaches 3072, queued bytes reach 12288 or groups reach 24; resumes when all are at most 1024, 4096 and 12 respectively. Intentional pauses suppress stalled-stream timeout. Reset/cleanup retains established FE and FC semantics. No automatic GM remapping or reboot. Host still computes 25/30 Hz groups; 127-byte frame limit.

Both engines use hardware UARTs; no Arduino, NeoSWSerial or USB debug. MIDI DIN serialization and physical RS-232 rates remain limiting factors. Cleanup can cut synth tails.

## Source documentation

[Source guide](SOURCE-GUIDE.md) explains the modules, timing, interrupt ownership and protocol. Inline comments document the existing firmware behaviour. No wire protocol changes for PICOFILE v2.1.

## Build or download

**[Windows 11 build guide](WINDOWS11.md)** includes official Pico VS Code extension setup, PowerShell build wrapper and WSL2 alternative.

[GitHub Actions](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions) builds all four profiles, checks UF2 structure and packages them with checksums and Pico CMD files. Select a successful run and its GMIDI-Pico2-UF2 artifact.

Install CMake, Arm GNU embedded toolchain and [Pico SDK](https://github.com/raspberrypi/pico-sdk) with submodules. From a suitable workspace:

```sh
git clone --branch 2.2.0 --recurse-submodules https://github.com/raspberrypi/pico-sdk.git
export PICO_SDK_PATH="$PWD/pico-sdk"
# Change into this firmware directory before running:
cmake -S . -B build -DPICO_BOARD=pico2 -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
```

For Windows use the dedicated guide above. Copy the matching UF2 from build/ to the BOOTSEL-mounted Pico drive. Start with 9600 baud. CLOCK_LEAD_US is a burst-only setting (40000–160000; default 80000).

## Validation

```sh
g++ -std=c++17 -O2 -Wall -Wextra test_engine.cpp -o engine-test
./engine-test
g++ -std=c++17 -O2 -Wall -Wextra test_native.cpp -o test-native
./test-native
```

In the previous v2.0 package, all four RP2350 firmware profiles compiled, passed UF2 structural validation and were packaged successfully with the CMD files and SHA-256 checksums in [build 46267995254](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46267995254). [Download firmware package (GitHub sign-in may be required)](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46267995254/artifacts/15311924658). The workflow also reproduced all three Z80 CMD files and passed 87 GMIDI, 36 PICOMIDI and 13 PICOFILE mock checks, 23 Pico engine/flow cases and native parser/upload tests. Hardware playback, CTS polarity and actual MIDI timing remain unverified. For later builds see [Actions](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions).

The prior native UF2s remain compatible with PICOFILE v2.1. The older artifact contains a v2.0 CMD; obtain the new CMD from the repository. Windows build instructions and wrapper have not been executed locally.

## References

- [Official Pico SDK](https://github.com/raspberrypi/pico-sdk)
- [Pico hardware documentation](https://www.raspberrypi.com/documentation/microcontrollers/pico-series.html)
- [TI MAX3232](https://www.ti.com/product/MAX3232), [SN74AHCT125](https://www.ti.com/product/SN74AHCT125), [MIDI DIN electrical specification](https://midi.org/5-pin-din-electrical-specs)
