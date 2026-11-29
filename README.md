# TRS-80 Model III — Universal General MIDI player

**GMIDI v0.8 (experimental)** is the sole player for the Model III RS-232 MIDI OUT interface. One native Z80 executable, one matching Nano firmware, one wiring diagram. GM1, GM2 and file-controlled MIDI 1.0 playback; SMF Format 0 and 1. No instrument remapping.

## Downloads and installation

- [GMIDI.CMD](player/gmidi/GMIDI.CMD) — 10,696 bytes; load 6000h–891Bh, entry 6000h.
- [GMIDI Nano v0.5 firmware](player/gmidi/firmware/GMIDI_NANO/GMIDI_NANO.ino) — **upload matching firmware**; default 9600 baud, NeoSWSerial library (Arduino Library Manager), classic ATmega328P Nano 5 V/16 MHz.
- [Z80 source](player/gmidi/GMIDI.ASM), [assembler](player/gmidi/build.py), [software regression](player/gmidi/test_gmidi.js).

Use Model III with 48 KB, LDOS 5.3.1 and FreHD. Import CMD in binary as GMIDI/CMD, place .MID files on FAT SD card, run GMIDI. Select a file and choose playback. Power-cycle bridge before first test. Start with RAW 9600, matching 25/30 Hz LDOS clock. No receiver detection.

## Hardware

![RS-232 MIDI OUT prototype](hardware/minimal-midi-out.svg)

TRS-80 DB25 TX pin 2 to MAX3232 R1IN; pin 7 signal ground. R1OUT to Nano D10; Nano D1 hardware TX at 31250 baud to MIDI OUT via 220 ohm to DIN pin 5, +5 V via 220 ohm to pin 4, output ground to pin 2. Pins 1/3 unconnected. Verify connector numbering and module voltage ratings; never feed RS-232 voltage directly into Nano. Prototype direct TX driver, not electrically certified. No MIDI IN. Disconnect MIDI during firmware upload.

## Playback menu

| Key | Function |
| --- | --- |
| F | File-controlled initialisation (default; no injected GM reset) |
| G | GM1 System On |
| H | GM2 System On |
| 2 / 3 | RAW 9600, 25 / 30 Hz |
| 4 / 5 | Buffered 9600, 25 / 30 Hz |
| 6 / 7 | MIDI Clock 9600, 25 / 30 Hz |
| 8 / 9 | Experimental MIDI Clock 19200, 25 / 30 Hz; recompile Nano HOST_BAUD |
| CLEAR | Stop and return to current file list |
| BREAK | Stop and exit to LDOS |
| End of song | Automatically return to current file list |

The playback screen shows file, original format, track count, selected initialisation, channel program/bank/peak velocity, baud, tick frequency, clock setting, source and PPQN. Select G or H only when the receiver supports the mapping. File resets can still change the mapping. For hybrid native/GM2 music on Roland GAIA SH-01, set its native channel to the native part (e.g. channel 1); 15 PCM parts remain. SC-55 uses GM1/GS rather than GM2.

## File handling and limitations

Format 0 streams directly. Format 1 merges up to 16 tracks: A automatic RAM first, R RAM only, S SD creates /GMIDOUT.MID (never overwrites). Back up SD before conversion, remove incomplete output after interrupted conversion. RAM depends on LDOS HIGH$ and stack; SD conversion limited to 65535 input/output bytes. PPQN only, max individual delta/length 65535. No Format 2, SMPTE division, MIDI 2.0 UMP, arbitrary or split SysEx. Channel events and bank selections preserved; validated complete GM1/GM2 On/Off, broadcast master volume/fine tuning and restricted checksum-valid GS DT1 pass through. Other SysEx skipped. No guarantee that every standard MIDI file is playable, especially dense files or device-specific patches. Clock frames max 127 bytes. Serial 9600 8N1 ceiling is 960 bytes/s before protocol overhead. No ACK or flow control.

## Standard demo files

Four original short instrumental diagnostic files, all using standard GM mappings (channels 2–6 and 10; channel 1 unused).

| Mapping | Format 0 | Format 1 |
| --- | --- | --- |
| GM1 | [GM1FMT0.MID](player/gmidi/demos/GM1FMT0.MID) | [GM1FMT1.MID](player/gmidi/demos/GM1FMT1.MID) |
| GM2 | [GM2FMT0.MID](player/gmidi/demos/GM2FMT0.MID) | [GM2FMT1.MID](player/gmidi/demos/GM2FMT1.MID) |

Each contains its own system-on message and melodic/percussion bank, programs and notes. Test with F and RAW first.

## Serial recovery

Nano v0.5 uses FE to purge pending data, stop clock, terminate partial SysEx and silence all channels without resetting GM mapping or rebooting. The host sends FE before each song and on CLEAR, waits 20 nominal ticks (0.67–0.80 s) with a finite fallback, and reopens the directory after successful FreHD CLOSE. UART timeout on CLEAR preserves browser return; a failed CLOSE prevents unsafe reopen. Old firmware must be replaced: its FE behavior differs. FC is abort; FD/F9 legacy buffered start, F8 tick, FA drain; F6 + rate starts framed clock, F1 six tempo nibbles, F2/F3 length and payload. Private tokens never forwarded as musical bytes.

## Build and test

From player/gmidi: `python build.py`, then `node test_gmidi.js`. 84 restricted software checks passed: 72 combinations of playback path, initialisation and transport including EOF return, four CLEAR/restart modes, UART failure, frozen guard, default file-controlled startup, four consecutive-song directory tests and explicit BREAK. Previous CMD reproduced byte-for-byte; new load records round-tripped. Prior hardware reports of no audio and CLEAR failure are not yet confirmed fixed on physical hardware. New Nano firmware has not been AVR-compiled or physically tested in this revision. No cycle-accurate timing or actual SD writes tested.

## Credits

MIT license. FreHD by Frédéric Vecoven ([project](https://www.vecoven.com/trs80/trs80.html), [source](https://github.com/fvecoven/FreHDv1)); George Phillips for TRS-80/FreHD browser and reader references; Timothy Mann for EXPORT2 references; SlashDevin for NeoSWSerial (external dependency). [MIDI specifications](https://midi.org/). Original Git history retained; discontinued implementations are not part of the current branch.

### v0.8 — End-of-file return

Physical feedback showed Mode 9 ending normally at LDOS rather than returning to the browser. Natural EOF now sends the existing RAW cleanup or buffered final/drain marker, then returns to the same directory after a successful close. Buffered EOF includes a bounded 20-tick tail guard (not an acknowledgment). CLEAR remains immediate cancellation, BREAK exits; failures can still exit safely. Firmware v0.5 is unchanged. Mode 9 requires HOST_BAUD=19200, not the default 9600. Physical retest pending.
