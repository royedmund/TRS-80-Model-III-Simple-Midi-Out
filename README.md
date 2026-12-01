# TRS-80 Model III — RS-232 General MIDI OUT

Play Standard MIDI Files from FreHD on a Model III with 48 KB RAM and LDOS 5.3.1. Four independently maintained wired firmware implementations. USB power and programming only; MIDI output is DIN-5 at 31250 baud.

## Device folders

- [Nano](Nano/)
- [Mega2560](Mega2560/)
- [Pico2](Pico2/)
- [MidiMuso](MidiMuso/)
- [ESP32](ESP32/)
- [Shared](Shared/) — common source, tests and MIDI demos

## Choose your interface

| Hardware | TRS-80 player | Firmware and installation |
|---|---|---|
| Arduino Nano ATmega328P | [NANOMIDI.CMD](Nano/NANOMIDI.CMD) | [Nano CTS guide](Nano/NANOMIDI.md) |
| Arduino Mega 2560 | [NANOMIDI.CMD](Nano/NANOMIDI.CMD) | [Independent Mega firmware and wiring](Mega2560/) |
| Pico 2 / MidiMuso | [PICOFILE.CMD](Pico2/PICOFILE.CMD) | [Native firmware](Pico2/firmware/GMIDI_PICO2/README.md) |
| NodeMCU ESP-32S V1.1 | [ESP32MID.CMD](ESP32/ESP32MID.CMD) | [Independent ESP32 build and wiring](ESP32/README.md) |

Match host and firmware at 9600 or 19200 baud. Start at 9600. Never connect RS232 voltage directly to MCU GPIO. Verify CTS polarity and board wiring before use.

## Hardware

### Nano
![Nano CTS schematic](Nano/hardware/nano-rs232-cts.svg)

D10 host RX, D1 MIDI TX, D4 active-low RTS via MAX3232. Download all sketch headers from [GMIDI_NANO](Nano/firmware/GMIDI_NANO/). NeoSWSerial 3.0.5; optional MIDI Library 5.0.2 with USE_MIDI_LIBRARY. Baseline remains default until benchmarked.

### Mega 2560
[Hardware UART firmware and schematic](Mega2560/): D19 RX1, D16 TX2, D22 RTS, 4096-byte FIFO, 1024-byte interrupt-driven RX ring with UART error detection. Reuses NANOMIDI framed protocol. No software serial. Experimental.

![Mega direct MIDI wiring](Mega2560/hardware/rs232-midi-direct.svg)

![Mega breadboard layout](Mega2560/hardware/rs232-midi-breadboard.svg)

[Wiring and breadboard hole table](Mega2560/hardware/wiring.md) · [Direct BOM](Mega2560/hardware/bom-direct.csv). D18 return path is for planned v0.3 CRC/ACK/retry; current v0.2 uses RX and CTS only.

### Pico 2 and MidiMuso
![Pico 2 breadboard](Pico2/hardware/pico2-bidirectional-breadboard.svg)

[Pico 2 wiring](Pico2/hardware/pico2-bidirectional.md) · [BOM](Pico2/hardware/pico2-bom.csv) · [MidiMuso wiring](MidiMuso/hardware/midimuso-pico2-rs232.md) · [MidiMuso BOM](MidiMuso/hardware/midimuso-pico2-bom.csv). MidiMuso board: [supplier](https://www.tindie.com/products/Robertron2084/pico-midi/). Existing Pico firmware and supported burst implementation unchanged.

### ESP32
[ESP32 firmware, GPIO configuration and wiring](ESP32/). NodeMCU ESP-32S V1.1 with external 3.3 V MAX3232CPE and inverted UART BC547 MIDI driver. GPIO17 TX, GPIO34 RX, GPIO26 RTS and GPIO35 CTS; GPIO25 MIDI TX. See [wiring](ESP32/hardware/wiring.md) and [BOM](ESP32/hardware/bom.csv). Native file upload, independent A6 handshake, CRC and status replies. Experimental.

## Playback

Copy original MID files to FreHD SD. Import the matching CMD in binary mode and run it under LDOS. Select a file; use the matching baud and CTS polarity. See [Nano controls](Nano/NANOMIDI.md), [Pico controls](Pico2/PICOFILE.md) and [ESP32 controls](ESP32/README.md). CLEAR returns to the file list during native playback; BREAK exits.

Native Pico and ESP32 process SMF format 0/1, PPQN, up to 64 tracks and a target 256 KiB arena (ESP32 runtime allocation may be smaller). Tempo, running-status input and selected SysEx supported. Complete file transfer precedes playback. Format 2, SMPTE and arbitrary SysEx unsupported. Nano and Mega use framed streaming. All platforms retain serial flow control and bounded cleanup. Dense MIDI remains limited by the DIN rate.

## Builds and tests

- [Mega2560 build](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/workflows/mega2560.yml)
- [Nano build](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/workflows/nano.yml)
- [Pico build](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/workflows/pico2.yml)
- [ESP32 and Nano library comparison](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/workflows/wired-midi-library.yml)

ESP32: run python3 build.py ESP32MID in ESP32; Arduino ESP32 core 3.0.7 and MIDI Library 5.0.2. CI packages CMD and both baud firmware profiles. Check workflow result before using binaries. ESP32 compilation and physical playback not yet verified. Existing Pico build/test history is recorded in its guide.

## Test MIDI files

[GM1 format 0](Shared/demos/GM1FMT0.MID) · [GM1 format 1](Shared/demos/GM1FMT1.MID) · [GM2 format 0](Shared/demos/GM2FMT0.MID) · [GM2 format 1](Shared/demos/GM2FMT1.MID). Use GM1 for Roland SC-55.

## Credits

MIT project. FreHD by Frédéric Vecoven ([source](https://github.com/fvecoven/FreHDv1)); George Phillips for FreHD reader references; Timothy Mann for EXPORT2; SlashDevin for NeoSWSerial; François Best and contributors for [Arduino MIDI Library](https://github.com/FortySevenEffects/arduino_midi_library). [Library policy and references](MIDI-LIBRARIES.md). [MIDI specifications](https://midi.org/).

## Available-parts alternative: 74HCT244

[74HCT244 wiring and schematic](Shared/hardware/74hct244-midi-out.md). Use existing DIP-20 stock in place of the external 74HCT125/74AHCT125 where required. Preferred parts for new purchases remain the 125 devices. Retain the existing 220 ohm output resistors. No firmware changes; hardware validation pending.

## Complete 74HCT244 circuit diagrams

The available-parts prototype option is documented for the Nano, Mega, Pico and MidiMuso devices. 74HCT125 and 74AHCT125 remain preferred for new purchases.

- [Arduino Mega 2560 — complete schematic](Mega2560/hardware/rs232-midi-74hct244.svg)
- [Arduino Nano — complete schematic](Nano/hardware/rs232-midi-74hct244.svg)
- [Raspberry Pi Pico 2 — complete schematic](Pico2/hardware/rs232-midi-74hct244.svg)
- [MidiMuso + Pico 2 — complete schematic](MidiMuso/hardware/rs232-midi-74hct244.svg)

[Common buffer pin table and component details](Shared/hardware/74hct244-midi-out.md). All diagrams are module-level schematics with logical pin numbers, not PCB layouts. Physical verification pending.
