# TRS-80 Model III — Universal MIDI OUT

**PICOFILE v2.1** is the primary development version. The Model III browses the FreHD SD card and uploads the original Standard MIDI File to a Raspberry Pi Pico 2, which handles track merging, tempo and MIDI playback. The updated Arduino Nano CTS player and Pico burst player remain available for existing hardware.

## Experimental wired MIDI library development
See [library policy](MIDI-LIBRARIES.md) and [independent ESP32MID prototype](player/gmidi/ESP32/README.md). Nano optional `USE_MIDI_LIBRARY` profile and ESP32 use FortySevenEffects MIDI Library 5.0.2 for generated cleanup messages; raw timed output retained. Pico/MidiMuso sources unchanged. No USB MIDI or wireless. Builds and physical validation pending.

## Hardware option A — MidiMuso picoMIDI V1.1

Board supplier: [MidiMuso picoMIDI on Tindie](https://www.tindie.com/products/Robertron2084/pico-midi/). This implementation is powered exclusively by +5 V from the Pico 2 USB connector. No external 12 V or Eurorack supply; J16 USB power override remains open. The MAX3232 uses the Pico's regulated 3.3 V output, while the MIDI output buffers and AHCT125 use USB VBUS.

![MidiMuso interface connection diagram](hardware/midimuso-pico2-rs232.svg)

[Complete MidiMuso wiring, jumper configuration and first-test procedure](hardware/midimuso-pico2-rs232.md) · [MidiMuso BOM](hardware/midimuso-pico2-bom.csv). Uses the same native PICOFILE v2.1 firmware, RS-232/CTS pin assignments and UART1 GP4 playback. Initial configuration mirrors two MIDI OUT sockets; external 74AHCT125 level shift feeds selector commons with all shunts removed. MIDI IN and DIP switches unused. Experimental, not electrically tested.

## Hardware option B — original Pico 2 bidirectional breadboard

![Pico 2 bidirectional breadboard layout](hardware/pico2-bidirectional-breadboard.svg)

[Numbered breadboard placement, complete wiring table and safety checks](hardware/pico2-bidirectional.md) · [Bill of materials (CSV)](hardware/pico2-bom.csv)

| TRS-80 DB25 | MAX3232 channel | Pico 2 |
| --- | --- | --- |
| 2 TXD | R1IN → R1OUT | GP1 / pin 2 |
| 3 RXD | T2OUT ← T2IN | GP0 / pin 1 |
| 5 CTS | T1OUT ← T1IN | GP3 / pin 5 |
| 4 RTS (optional, reserved) | R2IN → R2OUT | GP2 / pin 4 |
| 7 signal ground | GND | Common GND |

Use a 3.3 V-compatible MAX3232 breakout exposing both drivers and receivers. GP3 implements active-low software RTS, with a 10 kΩ pull-up to 3.3 V. GP2 is reserved and is not required. GP4 (physical pin 6) drives MIDI OUT through a 5 V 74AHCT125 and two 220 Ω resistors. USB supplies VBUS (pin 40) and the regulated 3V3 OUT (pin 36). Keep the rails separate; never connect 5 V TTL or RS-232 voltage directly to Pico GPIO. Use the numbered connection table rather than inferring connections from the drawing. Verify actual module/socket numbering and CTS polarity before testing. Prototype not electrically verified.

## Choose the matching player and firmware

| TRS-80 executable | Bridge firmware | Description |
| --- | --- | --- |
| **[PICOFILE.CMD](player/gmidi/PICOFILE.CMD)** (3,089 bytes) | `picomidi_native_9600.uf2` or `picomidi_native_19200.uf2` | Recommended development target; complete file upload, CRC, acknowledgements and native timing |
| [PICOMIDI.CMD](player/gmidi/PICOMIDI.CMD) (10,750 bytes) | `gmidi_pico2_9600.uf2` or `gmidi_pico2_19200.uf2` (burst v1.2) | CTS-controlled bursts; Z80 timing and hybrid conversion retained |
| **[NANOMIDI.CMD](player/gmidi/NANOMIDI.CMD)** (10,195 bytes) | [Nano v0.8 CTS firmware](player/gmidi/firmware/GMIDI_NANO/GMIDI_NANO.ino) | Dedicated Nano framed-only playback, RTS/CTS |
| [GMIDI.CMD](player/gmidi/GMIDI.CMD) (10,396 bytes) | [Historical Nano v0.5](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/blob/cce99755e87808afae19b09674c9f48178f83193/player/gmidi/firmware/GMIDI_NANO/GMIDI_NANO.ino) or compatible Pico burst firmware | Legacy one-way protocol |

Do not mix native-file and burst protocols. Match the host and firmware baud rates. [Firmware build/download guide](player/gmidi/firmware/GMIDI_PICO2/README.md).

## Arduino Nano with hardware flow control

![Complete Arduino Nano RS-232 CTS and MIDI OUT schematic](hardware/nano-rs232-cts.svg)

[New NANOMIDI player, D4 RTS wiring, Arduino IDE/CLI build and tests](player/gmidi/NANOMIDI.md). The classic ATmega328P uses D10 host RX, D1 MIDI TX, D4 software RTS to MAX3232 and a 10k pull-up. Use a 5 V-compatible MAX3232 module on the Nano's USB-derived 5 V rail. No bidirectional data or native-file processing. 31 Z80 mock cases passed; [Nano build workflow](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/workflows/nano.yml) compiles both baud profiles. Nano v0.8 adds decoder backpressure at complete frame boundaries, retaining v0.7 tempo and flow-polling optimisations; build and physical performance remain unverified. Download both [GMIDI_NANO.ino](player/gmidi/firmware/GMIDI_NANO/GMIDI_NANO.ino) and [flow.hpp](player/gmidi/firmware/GMIDI_NANO/flow.hpp) into the same Arduino sketch folder. The existing NANOMIDI v1.0 host remains compatible.

## Getting started with PICOFILE

Use a TRS-80 Model III with 48 KB, LDOS 5.3.1 and FreHD. Place original .MID files on the FAT SD card. Import PICOFILE.CMD in binary mode as PICOFILE/CMD and run PICOFILE. Flash the matching native Pico firmware using BOOTSEL before launching the player.

| Control | Function |
| --- | --- |
| 1–9 | Select file from FreHD directory |
| ENTER | Upload using remembered baud (initial 9600) |
| D | Upload at 9600 baud |
| F | Upload at 19200 baud (matching UF2 required) |
| P | Toggle CTS status polarity |
| CLEAR during playback | Stop and return to current file list |
| BREAK | Stop and exit to LDOS |

Progress dots indicate uploaded blocks. The player displays Pico file-buffer occupancy and polls playback status. Normal EOF returns to the directory. During upload, CLEAR/BREAK exits; allow four seconds before retrying. Start with 9600 baud and the supplied GM1 demo. No forced GM initialisation or 16-channel dashboard in PICOFILE yet.

## Native-file playback architecture

TRS-80 / FreHD → 128-byte CRC-checked blocks → Pico 2 SRAM → SMF track merge and microsecond scheduler → 31250-baud DIN MIDI OUT. Acknowledgements and status replies travel back via DB25 RXD. CTS protects the receive buffer.

- 256 KiB maximum original file, up to 64 tracks.
- SMF Format 0 and 1 (PPQN); independent track running status, stable track merge, tempo changes and four-byte VLQs.
- No temporary FreHD writes or LDOS 25/30 Hz musical quantisation.
- GM1/GM2 bank and channel messages preserved; selected validated SysEx messages supported. MIDI Clock generated locally at 24 PPQN.
- Complete upload before playback; CRC failures abort rather than retry automatically. Three-second heartbeat watchdog during playback.
- Format 2, SMPTE division and arbitrary SysEx are not supported. The physical UART limits remain 960/1920 bytes/s at 9600/19200 baud and 3125 bytes/s on DIN MIDI. Actual timing depends on hardware and event density.

[Native protocol, operation and limitations](player/gmidi/PICOFILE.md).

## Diagnostic MIDI files

| Mapping | Format 0 | Format 1 |
| --- | --- | --- |
| GM1 | [GM1FMT0.MID](player/gmidi/demos/GM1FMT0.MID) | [GM1FMT1.MID](player/gmidi/demos/GM1FMT1.MID) |
| GM2 | [GM2FMT0.MID](player/gmidi/demos/GM2FMT0.MID) | [GM2FMT1.MID](player/gmidi/demos/GM2FMT1.MID) |

Each demo contains its own system-on message and uses channels 2–6 and 10. Use GM1/GS for Roland SC-55; the GAIA SH-01 supports GM2 PCM parts, with its selected native synth channel reserved. Configure the receiving synth accordingly.

## Build and validation

**[Windows 11 setup and UF2 build guide](player/gmidi/firmware/GMIDI_PICO2/WINDOWS11.md)** · **[Ubuntu / Debian setup and UF2 build guide](player/gmidi/firmware/GMIDI_PICO2/LINUX.md)** · [Firmware source guide](player/gmidi/firmware/GMIDI_PICO2/SOURCE-GUIDE.md) · [PowerShell build script](player/gmidi/firmware/GMIDI_PICO2/build-windows.ps1) · [Linux build script](player/gmidi/firmware/GMIDI_PICO2/build-linux.sh).

PICOFILE v2.1 passed 25 Z80 mock tests and reduced simulated instruction counts by approximately 30–35% on benchmark transfers while preserving the exact wire bytes. [Optimisation notes](player/gmidi/PICOFILE.md#picofile-v21-optimisation). Native firmware protocol is unchanged. The current v2.1 package is available below.

The PICOFILE v2.1 [Ubuntu 24.04 CI build](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46269837541) completed successfully: all four RP2350 firmware profiles compiled, passed UF2 structural checks and were packaged with both Pico CMD files and SHA-256 checksums. All Z80 rebuild, regression and desktop firmware tests passed. [Download the v2.1 build package](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46269837541/artifacts/15313383916) (GitHub sign-in may be required). Physical playback and CTS polarity remain unverified. Native Windows and Debian-specific builds have not been independently run.

[Native Pico SDK build guide](player/gmidi/firmware/GMIDI_PICO2/README.md) · [GitHub Actions firmware artifacts](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions).

## Retained implementations

- [PICOMIDI v1.1 — burst player, CTS, benchmarks and controls](player/gmidi/PICOMIDI.md): useful for streaming files or keeping the original dashboard and hybrid conversion workflow.
- [GMIDI v0.9 — legacy Nano installation, controls and hardware](player/gmidi/GMIDI-LEGACY.md): unchanged original player and archived v0.5 Nano sketch (use NANOMIDI for new CTS hardware).
- [Legacy performance measurements](player/gmidi/PERFORMANCE.md).

## Credits

MIT license. FreHD by Frédéric Vecoven ([project](https://www.vecoven.com/trs80/trs80.html), [source](https://github.com/fvecoven/FreHDv1)); George Phillips for TRS-80/FreHD browser and reader references; Timothy Mann for EXPORT2 references; SlashDevin for NeoSWSerial (legacy external dependency). [Official Pico SDK](https://github.com/raspberrypi/pico-sdk) and [MIDI specifications](https://midi.org/). Original Git history retained.
