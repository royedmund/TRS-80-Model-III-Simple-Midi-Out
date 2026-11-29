# GMIDI v0.4 — Hybrid General MIDI player (experimental)

Native Z80 player for TRS-80 Model III / LDOS 5.3.1, 48 KB RAM, FreHD. [GMIDI.CMD](GMIDI.CMD) is 9,390 bytes, loads 6000h–8415h, entry 6000h. Import as GMIDI/CMD in binary mode and type GMIDI. MIDI files on FAT SD use dot extensions, e.g. SONG.MID; LDOS command files use slash extensions, e.g. GMIDI/CMD.

## Format 0 and Format 1

Format 0 streams directly from FreHD, unchanged. Format 1 (1–16 tracks, PPQN) prompts:

- A/a — automatic: first try RAM; if the bounded arena fills, prompt S to approve creating the new SD file, or CLEAR to cancel. Conversion restarts from the original file.
- R/r — RAM only: load original track data into available RAM, merge to a complete independent Format 0 SMF image, then play the RAM track. No SD writes. Arena begins at 8416h; capped by LDOS HIGH$ (4411h) and, where applicable, saved stack minus 512 bytes. Available memory varies with resident drivers.
- S/s — SD-backed conversion: create **/GMIDOUT.MID** in FAT root, merge through a 255-byte source cache and 255-byte output buffer using independent per-track offsets, finish the MTrk length, close and reopen the saved Format 0 file for playback. It is permanent and can be replayed directly. Does not invoke IMPORT2/EXPORT2. One auxiliary file handle means alternating source/output opens and seeks; conversion can be slow on physical FreHD.

**Safety:** SD mode uses FatFS CREATE_NEW|WRITE (06h) and refuses an existing /GMIDOUT.MID; original file never opened for writing. Move or rename the old output on a PC before the next SD conversion. Use a backed-up/test SD card initially. If CLEAR/BREAK, write failure, malformed event or power loss interrupts conversion, a partial output may remain; delete it manually and do not use it. The track length is zero until final patching; no playback until successful close/reopen. No automatic deletion or overwrite.

Merge preserves absolute tick times, stable source-track order for simultaneous events, independent track running status, channel events, metadata, tempo changes and complete original SysEx data in the converted file. It expands running status into explicit statuses, replaces nonfinal track EOT with harmless empty sequencer-specific meta events to retain timing, and writes one final EOT. Output may be larger than the input. Playback still uses existing restricted SysEx policy (GM System On and admitted Roland GS DT1; other SysEx skipped) and skips non-tempo metadata, including SMPTE offset. No Format 2 or SMPTE division. Fixed 6-byte SMF header, max 16 tracks, 16-bit per-event VLQ delta/length (0–65535), 32-bit absolute ticks. SD mode accepts input and output each up to 65,535 bytes; larger files require PC conversion. Format 0 direct streaming remains 32-bit track length. The existing clock frame maximum of 127 MIDI payload bytes per 25/30 Hz interval remains; dense groups can abort.

## Matching Nano firmware

Use existing [GMIDI Nano v0.4](firmware/GMIDI_NANO/GMIDI_NANO.ino) (unchanged). D10/MAX3232 RX, D1 MIDI TX, NeoSWSerial. No wiring changes. Default 9600 baud, 80ms clock lead. Host baud must match uploaded firmware, no autobaud.

| Keys | Baud | Mode |
|---|---:|---|
| 2/3 | 9600 | Raw MIDI 25/30 Hz |
| 4/5 | 9600 | Legacy buffered 25/30 Hz |
| 6/7 | 9600 | Framed MIDI Clock 25/30 Hz |
| 8/9 | 19200 | Experimental fast MIDI Clock 25/30 Hz |

All 16 channels displayed; serial priority retained. N/n next, R/r restart, U/u parent. CLEAR during playback sends private FE reset, Nano discards music and stops MIDI Clock, sends CC64/120/123 and GM System On, flushes and waits 100ms, then resets playback state (optional true reboot only on verified watchdog-safe Optiboot). Host waits 150 ticks (5–6s) before browsing. CLEAR during conversion returns to browser; BREAK exits without GM reset. EOF retains normal cleanup. Non-GM synths may ignore GM reset.

## Validation

Build: `python build.py`. Run `node test_gmidi.js` for Z80/FreHD mock regression. Optional `node test_gmidi.js "path/to/Allentown.mid"` checks a locally supplied Format 1 file small enough for the RAM test and compatible with mode 6. The copyrighted third-party arrangement is not distributed.

Allentown: original 10,812 bytes, seven tracks, 96 PPQN; both conversion paths produced identical 13,650-byte Format 0 image. Independent event comparison preserved 3,377 non-EOT events and absolute timestamps, including 1,672 positive-velocity Note On events. Mode 6 emitted 8,836 musical bytes and 4,615 timing intervals; SD output required 55 WRITE and 2,179 SEEK operations in the mock. The larger size reflects explicit event status and retained metadata. RAM arena required 24,392 bytes (10,742 input track bytes + 13,650 output). Real conversion time not measured.

All pre-existing Format 0 tests passed plus 18 new conversion checks. Physical LDOS/FreHD write/seek, actual memory availability, Nano output and audio remain unverified. See [TESTS.txt](TESTS.txt). Older GMIDI v0.3 remains at commit a05d580851ae09402115ad9cfcf2238b4bcf998d; other players unchanged.

## References and credits

- Frederic Vecoven, [FreHD project](https://www.vecoven.com/trs80/trs80.html), [FreHDv1 source](https://github.com/fvecoven/FreHDv1).
- [FreHD auxiliary file protocol implementation](https://github.com/fvecoven/FreHDv1/blob/7238011217a847c05849d4279f0f5003dde812c3/sw/trs_hard/trs_extra.c) — OPEN 03h, READ 04h, WRITE 05h, CLOSE 06h, SEEK 0Bh, one auxiliary file handle.
- Timothy Mann and Frederic Vecoven, [EXPORT2 reference](https://github.com/fvecoven/FreHDv1/blob/7238011217a847c05849d4279f0f5003dde812c3/sw/z80/utils/export2.z80) and [FatFS mode flags](https://github.com/fvecoven/FreHDv1/blob/7238011217a847c05849d4279f0f5003dde812c3/sw/trs_hard/FatFS/ff.h). Protocol references only; new merger and SD routines are project code, not a redistribution of upstream firmware.
- [LDOS 5.3.1 Model III SYS7 disassembly](https://www.trs-80.com/sub-disassem-dos-ldos-m3-sys07.htm) for HIGH$.
