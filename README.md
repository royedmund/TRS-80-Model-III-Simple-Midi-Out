# TRS-80 Model III — MIDIPLAY & PICOOTG

General MIDI Level 1 playback on a 48 KB TRS-80 Model III running LDOS 5.3.1 with FreHD. The Raspberry Pi Pico 2 acts as a native USB MIDI host and real-time MIDI coprocessor.

First audible end-to-end playback reported on 3 December 2026 with PICOOTG v0.2.1, a LEKATO USB MIDI adapter and Roland SC-55. The current v0.4 firmware adds live MIDI for games and native score players to the v0.2.2 diagnostic source; the Visual target also supports MIDITRAK telemetry. This new firmware is not yet cross-compiled or hardware verified. Preserve the working UF2; see the [working baseline](Pico2/OTG/WORKING-BASELINE.md) for the exact source revision.

## Architecture

```text
FreHD SD card -> MIDIPLAY/CMD (Z80)
                       |
               RS-232 / MAX3232
                       |
              Pico 2 / PICOOTG
           SMF parser + MIDI scheduler
                       |
              Native USB OTG host
                       |
              USB MIDI 1.0 adapter
                       |
              GM1 sound module
```

Original MIDI files are uploaded read-only in 128-byte CRC16-protected blocks. The Pico validates and schedules SMF Format 0/1 (PPQN), up to 64 tracks and 256 KiB per file. All 16 MIDI channels, tempo changes, running status and automatic GM1 reset are supported. Selected complete universal SysEx is forwarded; unsupported SysEx is counted and skipped. Formal GM1 compliance is not claimed.

## Build and use

- [MIDIPLAY.CMD](MIDIPLAY/MIDIPLAY.CMD) — 3,270-byte LDOS executable; [source and player guide](MIDIPLAY/README.md).
- [PICOOTGV, PICOOTG and PICOOTGTEST](Pico2/OTG/README.md) — firmware, wiring, Windows 11 build and diagnostics.
- [Known-working firmware checkpoint](Pico2/OTG/WORKING-BASELINE.md).
- [Original synthesizer demonstration collection](Demos/README.md) — Roland SC-55, Yamaha EMT-10 and Roland GAIA SH-01.

Windows 11, Python 3 and Pico SDK 2.3.0:

```powershell
git pull --ff-only origin main
python .\MIDIPLAY\build.py
cd .\Pico2\OTG\firmware
.\Build-PicoOTG.ps1 -Target Test -Baud 19200 -Clean
.\Build-PicoOTG.ps1 -Target Visual -Baud 19200
```

Back up the known-working UF2 before a clean build. Test PICOOTGTEST.uf2 before flashing the common PICOOTGV.uf2. The standalone test does not accept MIDIPLAY uploads. The Player target is available for file/live playback without visual telemetry; it is built from the same firmware source.

## MIDITRAK — graphical MIDI player (experimental)

[MIDITRAK/CMD](MIDITRAK/MIDITRAK.CMD) plays full original MIDI files, with 16-channel block-graphics activity meters using optional PICOOTGV firmware. Existing MIDIPLAY and PICOOTG remain supported; no editing or conversion. [Build and controls](MIDITRAK/README.md).

## Shared interface for all Model III MIDI projects

[Live MIDI and file playback protocol](INTERFACE.md). The central firmware now has an experimental v0.4 live MIDI mode for games and native score players; use the Visual build for a single firmware with file playback, live audio and MIDITRAK telemetry. Older hardware implementations are not supported. The [migration checkpoint](INTERFACE.md#project-migration-checkpoint--3-december-2026) records the related repository revisions and outstanding build/testing requirements. Use 8.3 filenames for all files transferred to LDOS.

## Hardware

MAX3232 at 3.3 V; Pico UART1 GP4 TX / GP5 RX; bidirectional serial, 19200 baud (or matching 9600), 8N1. Native USB OTG connects to the USB MIDI adapter. Regulated external 5 V to VBUS pin 40, ground pin 38. Disconnect external supply and OTG before PC flashing; disconnect PC before restoring external power. Never connect RS-232 voltage directly to GPIO.

## Development priorities

Repeatable startup, complete-song testing, playback timing and throughput, USB MIDI input. MIDI IN currently supports endpoint discovery only. Historical implementations remain in Git history, outside the supported source tree.

## Credits

- Project development and physical hardware testing by Roy Edmund Antaw.
- **ChatGPT Plus (OpenAI)** — collaborative software design, Z80 assembly, Pico firmware development, debugging and documentation assistance.
- Dave Robins — native USB controller driver derived from [usbmsc](https://github.com/evaderkrub/usbmsc); [MIT notice](Pico2/OTG/firmware/LICENSE-usbmsc).
- Frédéric Vecoven — [FreHD](https://github.com/fvecoven/FreHDv1); George Phillips — FreHD reader references; Timothy Mann — EXPORT2.
- MIDI Association — [General MIDI specifications](https://midi.org/general-midi).

MIT licensed; see [LICENSE](LICENSE).
