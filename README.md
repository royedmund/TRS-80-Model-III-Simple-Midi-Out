# TRS-80 Model III — RS-232 General MIDI

Play Standard MIDI Files from FreHD on a Model III with 48 KB RAM and LDOS 5.3.1.

## Common native GM1 player

[MIDIPLAY.CMD](MIDIPLAY/MIDIPLAY.CMD) · [Source and guide](MIDIPLAY/README.md). Experimental common Pico native file client; PICODIN protocol compatible, PICOOTG v0.2 player source implemented, tests pending. Not for Nano raw transport.

## Active interfaces

| Interface | Purpose | Status |
|---|---|---|
| [Arduino Nano](Nano/) | Simple RS-232 to DIN MIDI OUT | Active; retain existing Nano CTS transport |
| [Raspberry Pi Pico 2](Pico2/) | RS-232 to native USB MIDI host, using LEKATO USB MIDI adapter | USB branch retired from active development; see native DIN below |
| [MidiMuso](MidiMuso/) | Dedicated Pico 2 MIDI board | Deferred while hardware is being built |

Mega 2560 and ESP32 are retired; their source remains in Git history. No history rewrite.

## Nano
[NANOMIDI.CMD](Nano/NANOMIDI.CMD) · [Player guide](Nano/NANOMIDI.md) · [Firmware](Nano/firmware/GMIDI_NANO/) · [CTS schematic](Nano/hardware/nano-rs232-cts.svg).
Match baud and CTS polarity. Start at 9600 baud. [Nano build workflow](.github/workflows/nano.yml).

## Pico 2 USB

**Historical USB development target: [PICOUSB v0.4](Pico2/USB/README.md)** with PICONATIVE firmware. Upload the original SMF from FreHD into 256 KiB Pico SRAM using CRC16 and stop-and-wait acknowledgements. Native Format 0/1 playback, up to 64 tracks, microsecond scheduling, no temporary SD files or Z80 conversion. Explicit CRC NAK retries; lost ACK aborts. Both RS-232 directions required.

- [PICOUSB.CMD](Pico2/USB/PICOUSB.CMD) — native file player.
- [PICONATIVE firmware](Pico2/USB/firmware/) · [Windows 11 build guide](Pico2/USB/firmware/BUILD-WINDOWS.md) · [PowerShell script](Pico2/USB/firmware/Build-PicoNative.ps1).
- [PICOTEST.CMD](Pico2/USB/PICOTEST.CMD) and [PICORAW.CMD](Pico2/USB/PICORAW.CMD) — fallback diagnostics/raw playback; require PICOSERIAL v0.3.

Four-pin MAX3232 powered at 3.3 V, UART1 GP4 TX / GP5 RX, native USB OTG to LEKATO. Regulated 5 V to VBUS pin 40; GND pin 38. Disconnect PC USB before externally powering VBUS. No external MIDI transistor/buffer or RTS/CTS. Match 9600 or 19200 baud, 8N1.

Standalone scale and raw serial CANYON.MID playback on SC-55 reported working; minor timing errors and missing notes in raw mode. Both v0.3 baud builds compiled on Windows. New v0.4 CMD assembled; PICONATIVE v0.4.2 compiled and uploaded successfully; startup scale intermittent, native playback not yet verified. Raw v0.3 firmware source is not yet in this repository. Legacy native/burst firmware remains for deferred MidiMuso, not the active USB design.

## Active Pico 2 native DIN MIDI IN/OUT

[Native DIN build and interface guide](Pico2/DIN/README.md). Experimental v0.5.1, PIO TX GP10 and RX GP11; no TinyUSB host dependency. Existing PICOUSB.CMD remains the native playback client. USB source retained for historical reference only. DIN input firmware buffering and polling implemented; TRS-80 input client and physical tests pending.

## Independent USB host — first working playback

[PICOOTGTEST](Pico2/OTG/README.md) — native RP2350 USB host without TinyUSB, standalone descriptor and scale test plus experimental MIDIPLAY-compatible PICOOTG v0.2 player. PICODIN remains independent. Standalone USB transfer test passed and audible native playback reported with v0.2.1 on 3 December 2026. [Working baseline and build instructions](Pico2/OTG/WORKING-BASELINE.md). v0.2.2 remains untested.

## Shared resources
[Shared](Shared/) — reference source, tests and GM demos.
[GM1 format 0](Shared/demos/GM1FMT0.MID) · [GM1 format 1](Shared/demos/GM1FMT1.MID) · [GM2 format 0](Shared/demos/GM2FMT0.MID) · [GM2 format 1](Shared/demos/GM2FMT1.MID). Use GM1 for Roland SC-55.

Never connect RS-232 voltage directly to MCU GPIO.

## Credits
MIT project. FreHD by Frédéric Vecoven ([source](https://github.com/fvecoven/FreHDv1)); George Phillips for FreHD reader references; Timothy Mann for EXPORT2; SlashDevin for NeoSWSerial; François Best and contributors for [Arduino MIDI Library](https://github.com/FortySevenEffects/arduino_midi_library); [TinyUSB](https://github.com/hathach/tinyusb). [Library policy](MIDI-LIBRARIES.md) · [MIDI specifications](https://midi.org/).
