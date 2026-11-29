# GMIDI Pico 2 v1.2 — primary RS-232 MIDI OUT bridge (experimental)

Native C++17 / Raspberry Pi Pico SDK 2.x firmware for the RP2350 Pico 2 (non-W). Supports the unchanged GMIDI v0.9 Z80 executable and the new [PICOMIDI v1.1 burst player](../../PICOMIDI.md) over the existing RS-232 interface. The [original Nano v0.5 firmware](../GMIDI_NANO/GMIDI_NANO.ino) remains unchanged and available for legacy builds. This is not the separate parallel-port project.

## Design

- UART0 RX GP1 at 9600 or 19200 baud, 8N1, interrupt-driven hardware receiver and 4096-byte ring (4095 usable).
- UART1 TX GP4 at 31250 baud, 8N1. TX FIFO disabled to bound bytes queued ahead of MIDI Clock/Stop to the holding register and shift register. TX readiness checked before each normal service step.
- 16384-byte playback FIFO (32 times the Nano queue), complete-frame eligibility, overflow faults, 64-bit clock interval calculation, bounded all-channel cleanup. Host frame limit remains 127 payload bytes.
- No Arduino runtime, NeoSWSerial, software UART, per-note bitmap, dynamic allocation or second-core synchronization. Native hardware adapter is new; transport engine derives from Nano v0.5, preserving raw/legacy/framed modes. One core owns the parser/scheduler, RX interrupt handles ingress.
- Default framed lead 80 ms, legacy lead 160 ms. Pico burst starts with F6 59h/5Eh and accepts F4 + count (1–8) to expand silent groups. Burst uses a higher queue high-water threshold (12) and avoids the legacy low-water +200 µs slew. Standard modes retain prior thresholds. Configurable 40–160 ms framed lead. Queue capacity is headroom, not a target latency. Two-second stalled-stream timeout. USB/UART stdio disabled.
- FE clears queued data, closes partial SysEx, stops generated clock and transmits CC64/120/123 on all channels, waits 100 ms after UART drain, discards stale input. No hardware reboot or automatic GM remapping. FC/normal buffered EOF use bounded CC120/64/66/67/123 cleanup on all channels; may cut synth tails. F/G/H startup selection remains on GMIDI.

## Native-file option

[PICOFILE v2.0](../../PICOFILE.md) uses separate native.cpp targets, CRC and bidirectional transfer. Burst firmware uses GP3 software RTS with hysteresis over RX occupancy, queued bytes and timing groups. See [bidirectional breadboard wiring](../../../../hardware/pico2-bidirectional.md).

## Hardware

USB-powered prototype; see [wiring diagram](../../../../hardware/pico2-midi-out.svg) and [BOM](../../../../hardware/pico2-bom.csv).

| Signal | Connection |
| --- | --- |
| Host TX | TRS-80 DB25 pin 2 to MAX3232 R1IN |
| Ground | DB25 pin 7 to common signal ground |
| Host RX logic | MAX3232 R1OUT to GP1 (physical pin 2, UART0 RX) |
| MAX3232 power | Pico 3V3 OUT (pin 36), GND |
| MIDI TX logic | GP4 (physical pin 6, UART1 TX) to 74AHCT125 1A (DIP pin 2); 10k pull-up to 3.3 V |
| Driver power | 74AHCT125 VCC (14) to USB VBUS 5 V (Pico pin 40); GND (7) and /1OE (1) to common ground |
| DIN output | 74AHCT125 1Y (3) via 220 ohm to DIN pin 5; VBUS via 220 ohm to DIN pin 4; pin 2 source shield ground; pins 1/3 NC |
| Decoupling | 100 nF across AHCT supply; MAX3232 charge pump/decoupling per module |
| Spare gates | /OE pins 4,10,13 to 5 V; inputs 5,9,12 to GND; outputs NC |

Use a 3.3 V-compatible MAX3232 module. Verify actual R1IN/R1OUT and DB9 adaptor continuity. Pico GPIO is not 5 V tolerant; never connect RS-232 voltage or 5 V TTL directly. Use AHCT, not HC, for the 5 V buffer with 3.3 V logic. Do not connect the existing 5 V MIDI current loop directly to Pico GPIO. Power both rails from USB; do not backfeed VBUS. Check DIN numbering from the actual socket manufacturer's drawing. Prototype, not electrically certified; verify with scope before connecting a synth.

## Build with official Pico SDK

Install CMake, Arm GNU embedded toolchain and [Raspberry Pi Pico SDK](https://github.com/raspberrypi/pico-sdk) with submodules. API review used SDK 2.2.0.

```sh
git clone --branch 2.2.0 --recurse-submodules https://github.com/raspberrypi/pico-sdk.git
export PICO_SDK_PATH="$PWD/pico-sdk"
# From this firmware directory:
cmake -S . -B build -DPICO_BOARD=pico2 -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
```

In Windows PowerShell use `$env:PICO_SDK_PATH = "C:\path\to\pico-sdk"` instead of export. Build outputs expected: build/gmidi_pico2_9600.uf2 and build/gmidi_pico2_19200.uf2. Additional targets: picomidi_native_9600.uf2 and picomidi_native_19200.uf2. See Actions for compilation status. Hold BOOTSEL when connecting USB; copy matching UF2 to mounted drive. Start with 9600 (GMIDI modes 2–7); 19200 only with modes 8/9. No autobaud. For experimental 40 ms framed lead add -DCLOCK_LEAD_US=40000; first use default 80000.

## Validation

```sh
g++ -std=c++17 -O2 -Wall -Wextra test_engine.cpp -o engine-test
./engine-test
```

Exact v1.1 engine/test blobs 9df0a9c7930b01c863fd62b5757b4ee806a40a8e and d33a360ade5408218f58ddf46003b45c8df23142 compiled with desktop g++ and passed 17 mocked engine cases (nine original plus eight burst/recovery cases). Two inherited misleading-indentation warnings remain. The first SDK build failed because the engine variable panic conflicted with SDK panic(); it is now renamed cleanupActive. The updated [GitHub Actions workflow](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions) compiles both profiles and checks UF2 structure. Physical timing, electrical behavior and audio remain untested. Existing GMIDI.CMD and Nano source unchanged.

9600 and 19200 baud host limits remain 960 and 1920 bytes/s before overhead; MIDI DIN 3125 bytes/s. Large buffers cannot overcome host bandwidth or timing frame limits. No MIDI IN or automatic receiver detection.

## References

- [Official Pico SDK source](https://github.com/raspberrypi/pico-sdk), [SDK 2.2.0 UART header](https://github.com/raspberrypi/pico-sdk/blob/2.2.0/src/rp2_common/hardware_uart/include/hardware/uart.h)
- [Pico hardware documentation](https://www.raspberrypi.com/documentation/microcontrollers/pico-series.html)
- [TI MAX3232](https://www.ti.com/product/MAX3232), [SN74AHCT125](https://www.ti.com/product/SN74AHCT125), [MIDI DIN electrical specification](https://midi.org/5-pin-din-electrical-specs)
