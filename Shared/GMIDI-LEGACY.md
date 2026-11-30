# GMIDI v0.9 — retained Nano-compatible player

Legacy documentation only. For current Nano hardware see [NANOMIDI v1.0 and firmware v0.6](NANOMIDI.md). For new hardware use [PICOFILE and the bidirectional Pico 2 wiring](../../README.md).

## Interface previews

The following green-monochrome 64 × 16 screen illustrations are based on GMIDI v0.9's source and software mock. They are not photographs or actual emulator screenshots. Example filenames and screen placement are illustrative; the dashboard uses a captured mock playback screen with the demo filename substituted for the mock's TEST.MID.

| FreHD file browser | Format 1 conversion |
| --- | --- |
| ![File browser](../../assets/interface/file-browser.svg) | ![Conversion prompt](../../assets/interface/format1-conversion.svg) |
| **Playback settings** | **16-channel playback dashboard** |
| ![Playback settings](../../assets/interface/playback-options.svg) | ![Playback dashboard](../../assets/interface/playback-dashboard.svg) |

Select a MIDI file using 1–9. For Format 1, ENTER/A attempts RAM conversion; S creates a new SD output after confirmation. At the playback settings prompt, ENTER repeats the selected mode. CLEAR during playback returns to the directory, and BREAK exits to LDOS.

## Installation

[GMIDI.CMD](GMIDI.CMD) — 10,396 bytes; load 6000h–87F3h. [Nano v0.5 firmware (historical revision)](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/blob/cce99755e87808afae19b09674c9f48178f83193/player/gmidi/firmware/GMIDI_NANO/GMIDI_NANO.ino), classic ATmega328P with NeoSWSerial. Use binary IMPORT2 as GMIDI/CMD, LDOS 5.3.1, Model III 48 KB and FreHD. Place MIDI files on FAT SD. Run GMIDI, select file and begin with RAW 9600 and the matching LDOS tick rate. Compatible Pico burst firmware can also accept the original protocol.

## Legacy hardware — original Nano

![RS-232 MIDI OUT prototype](../../hardware/minimal-midi-out.svg)

TRS-80 DB25 TX pin 2 to MAX3232 R1IN; pin 7 signal ground. R1OUT to Nano D10; Nano D1 hardware TX at 31250 baud to MIDI OUT via 220 ohm to DIN pin 5, +5 V via 220 ohm to pin 4, output ground to pin 2. Pins 1/3 unconnected. Verify connector numbering and module voltage ratings; never feed RS-232 voltage directly into Nano. Prototype direct TX driver, not electrically certified. No MIDI IN. Disconnect MIDI during firmware upload.

## Playback menu

| Key | Function |
| --- | --- |
| ENTER | Play with last selected mode and initialization (initial default: mode 2, file-controlled) |
| F | File-controlled initialisation (initial default; no injected GM reset) |
| G | GM1 System On |
| H | GM2 System On |
| 2 / 3 | RAW 9600, 25 / 30 Hz |
| 4 / 5 | Buffered 9600, 25 / 30 Hz |
| 6 / 7 | MIDI Clock 9600, 25 / 30 Hz |
| 8 / 9 | Experimental MIDI Clock 19200, 25 / 30 Hz; use matching 19200 Pico UF2 target or Nano HOST_BAUD |
| CLEAR | Stop and return to current file list |
| BREAK | Stop and exit to LDOS |
| End of song | Automatically return to current file list |

The playback screen shows file, original format, track count, selected initialisation, channel program/bank/peak velocity, baud, tick frequency, clock setting, source and PPQN. Select G or H only when the receiver supports the mapping. File resets can still change the mapping. For hybrid native/GM2 music on Roland GAIA SH-01, set its native channel to the native part (e.g. channel 1); 15 PCM parts remain. SC-55 uses GM1/GS rather than GM2.

## File handling and limitations

Format 0 streams directly. Format 1 merges up to 16 tracks: ENTER/A automatic RAM first (S confirmation if fallback needed), R RAM only, S SD creates /GMIDOUT.MID (never overwrites). Back up SD before conversion, remove incomplete output after interrupted conversion. RAM depends on LDOS HIGH$ and stack; SD conversion limited to 65535 input/output bytes. PPQN only, max individual delta/length 65535. No Format 2, SMPTE division, MIDI 2.0 UMP, arbitrary or split SysEx. Channel events and bank selections preserved; validated complete GM1/GM2 On/Off, broadcast master volume/fine tuning and restricted checksum-valid GS DT1 pass through. Other SysEx skipped. No guarantee that every standard MIDI file is playable, especially dense files or device-specific patches. Clock frames max 127 bytes. Serial 9600 8N1 ceiling is 960 bytes/s before protocol overhead. GMIDI does not use CTS or acknowledgements.

## Serial recovery

The original Nano v0.5 uses FE to purge pending data, stop clock, terminate partial SysEx and silence all channels without resetting GM mapping or rebooting. The host sends FE before each song and on CLEAR, waits 20 nominal ticks (0.67–0.80 s) with a finite fallback, and reopens the directory after successful FreHD CLOSE. UART timeout on CLEAR preserves browser return; a failed CLOSE prevents unsafe reopen. Old firmware must be replaced: its FE behavior differs. FC is abort; FD/F9 legacy buffered start, F8 tick, FA drain; F6 + rate starts framed clock, F1 six tempo nibbles, F2/F3 length and payload. Private tokens never forwarded as musical bytes.

## Build and historical performance

Run python build.py and node test_gmidi.js. See [performance notes](PERFORMANCE.md). 87 mock checks passed in the latest cross-build; hardware playback and SD conversion remain unverified.
