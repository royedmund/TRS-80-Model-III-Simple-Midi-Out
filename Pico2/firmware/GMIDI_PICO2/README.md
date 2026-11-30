# Pico 2 MIDI OUT firmware — native and burst

Native C++17 / official Pico SDK 2.2.0, RP2350 Pico 2 non-W. Native file mode is the primary development target. The Nano CTS firmware is developed independently; see [NANOMIDI](../../../Nano/NANOMIDI.md).

## Firmware profiles

| Target UF2 | Matching executable | Protocol |
| --- | --- | --- |
| picomidi_native_9600.uf2 | PICOFILE.CMD | Native upload, 9600 |
| picomidi_native_19200.uf2 | PICOFILE.CMD | Native upload, 19200 |
| gmidi_pico2_9600.uf2 | PICOMIDI.CMD / GMIDI.CMD | Burst v1.2, 9600 |
| gmidi_pico2_19200.uf2 | PICOMIDI.CMD / GMIDI.CMD | Burst v1.2, 19200 |

[Native-file operation](../../PICOFILE.md) · [Burst operation](../../PICOMIDI.md). No autobaud or protocol autodetection.

## Hardware

The [MidiMuso V1.1 alternative hardware guide](../../../MidiMuso/hardware/midimuso-pico2-rs232.md) uses the same native firmware and GP4 TX with mirrored MIDI outputs through a level shifter. No firmware fork or new UF2 required. The MidiMuso configuration is USB +5 V powered only (J16 open; no 12 V or Eurorack supply); MAX3232 remains on regulated 3.3 V. [Board supplier (Tindie)](https://www.tindie.com/products/Robertron2084/pico-midi/). For the original design, use the [bidirectional breadboard layout and exact connection table](../../hardware/pico2-bidirectional.md) and [BOM](../../hardware/pico2-bom.csv). UART0 GP1 RX, GP0 TX (native replies); GP3 software RTS active low to MAX3232 T1IN; UART1 GP4 MIDI TX at 31250 baud. GP2 optional host RTS is reserved. Both firmware variants use GP3 for flow control. MAX3232 is powered at 3.3 V, AHCT125 at USB 5 V. Separate voltage rails, common signal ground, two 10k pull-ups and 100nF driver decoupling. Never connect 5 V or RS-232 signals directly to Pico GPIO.

## Native engine

`native.cpp`, `smf.hpp`, `upload.hpp`: 256 KiB SMF arena, CRC-16 stop-and-wait, 64 tracks, tempo-aware rational microsecond timing and MIDI Clock. 4096-byte RX ring; pause at 3072 bytes and resume at 1024. The host polls for status; no unsolicited replies. Complete upload before playback. Three-second host heartbeat watchdog. No dynamic allocation or software UART in playback.

## Burst engine v1.2

`main.cpp`, `engine.hpp`, `flow.hpp`: 4096-byte RX ring (4095 usable), 16384-byte playback FIFO, original raw/legacy/framed protocol plus F4 compressed empty groups. Default framed lead 80 ms, legacy 160 ms. GP3 pauses when RX reaches 3072, queued bytes reach 12288 or groups reach 24; resumes when all are at most 1024, 4096 and 12 respectively. Intentional pauses suppress stalled-stream timeout. Reset/cleanup retains established FE and FC semantics. No automatic GM remapping or reboot. Host still computes 25/30 Hz groups; 127-byte frame limit.

Both engines use hardware UARTs; no Arduino, NeoSWSerial or USB debug. MIDI DIN serialization and physical RS-232 rates remain limiting factors. Cleanup can cut synth tails.

## Source documentation

[Source guide](SOURCE-GUIDE.md) explains the modules, timing, interrupt ownership and protocol. Inline comments document the existing firmware behaviour. No wire protocol changes for PICOFILE v2.1.

## Build or download

Choose your build environment:

| Environment | Setup guide | Build command (from firmware directory) |
| --- | --- | --- |
| Windows 11, native | [WINDOWS11.md](WINDOWS11.md) | `.\\build-windows.ps1 -SdkPath $env:PICO_SDK_PATH` |
| Ubuntu / Debian | [LINUX.md](LINUX.md) | `bash build-linux.sh "$PICO_SDK_PATH"` |
| Windows 11, WSL2 | [WINDOWS11.md](WINDOWS11.md#wsl2-alternative-matches-linux-ci-toolchain) and [LINUX.md](LINUX.md) | `bash build-linux.sh "$PICO_SDK_PATH"` |

All environments use Pico SDK 2.2.0 and the same four CMake targets.

[GitHub Actions](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions) builds all four profiles, checks UF2 structure and packages them with checksums and Pico CMD files. Select a successful run and its GMIDI-Pico2-UF2 artifact.

Install the dependencies using the relevant guide, then build and copy one matching UF2 to the BOOTSEL volume. Start with 9600 baud. CLOCK_LEAD_US is a burst-only setting (40000–160000; default 80000).

## Validation

```sh
g++ -std=c++17 -O2 -Wall -Wextra test_engine.cpp -o engine-test
./engine-test
g++ -std=c++17 -O2 -Wall -Wextra test_native.cpp -o test-native
./test-native
```

The PICOFILE v2.1 [Ubuntu 24.04 CI build](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46269837541) completed successfully: all four RP2350 firmware profiles compiled, passed UF2 structural checks and were packaged with both Pico CMD files and SHA-256 checksums. All Z80 rebuild, regression and desktop firmware tests passed. [Download the v2.1 build package](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46269837541/artifacts/15313383916) (GitHub sign-in may be required). Physical playback and CTS polarity remain unverified. Native Windows and Debian-specific builds have not been independently run.

The Windows and Linux wrappers are convenience scripts; they have not been executed against the target toolchains locally. The successful Ubuntu CI used equivalent direct CMake commands.

## References

- [Official Pico SDK](https://github.com/raspberrypi/pico-sdk)
- [Pico hardware documentation](https://www.raspberrypi.com/documentation/microcontrollers/pico-series.html)
- [TI MAX3232](https://www.ti.com/product/MAX3232), [SN74AHCT125](https://www.ti.com/product/SN74AHCT125), [MIDI DIN electrical specification](https://midi.org/5-pin-din-electrical-specs)
