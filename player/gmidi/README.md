# GMIDI v0.6 — Hybrid General MIDI / GM2 player (experimental)

Native Z80 player for TRS-80 Model III / LDOS 5.3.1, 48 KB RAM, FreHD. [GMIDI.CMD](GMIDI.CMD) is 10,275 bytes, loads 6000h–877Eh, entry 6000h. Import as GMIDI/CMD in binary mode and type GMIDI. MIDI files on FAT SD use dot extensions, e.g. SONG.MID; LDOS command files use slash extensions, e.g. GMIDI/CMD.

## Format 0 and Format 1

Format 0 streams directly from FreHD, unchanged. Format 1 (1–16 tracks, PPQN) prompts:

- A/a — automatic: first try RAM; if the bounded arena fills, prompt S to approve creating the new SD file, or CLEAR to cancel. Conversion restarts from the original file.
- R/r — RAM only: load original track data into available RAM, merge to a complete independent Format 0 SMF image, then play the RAM track. No SD writes. Arena begins at 877Fh; capped by LDOS HIGH$ (4411h) and, where applicable, saved stack minus 512 bytes. Available memory varies with resident drivers.
- S/s — SD-backed conversion: create **/GMIDOUT.MID** in FAT root, merge through a 255-byte source cache and 255-byte output buffer using independent per-track offsets, finish the MTrk length, close and reopen the saved Format 0 file for playback. It is permanent and can be replayed directly. Does not invoke IMPORT2/EXPORT2. One auxiliary file handle means alternating source/output opens and seeks; conversion can be slow on physical FreHD.

**Safety:** SD mode uses FatFS CREATE_NEW|WRITE (06h) and refuses an existing /GMIDOUT.MID; original file never opened for writing. Move or rename the old output on a PC before the next SD conversion. Use a backed-up/test SD card initially. If CLEAR/BREAK, write failure, malformed event or power loss interrupts conversion, a partial output may remain; delete it manually and do not use it. The track length is zero until final patching; no playback until successful close/reopen. No automatic deletion or overwrite.

Merge preserves absolute tick times, stable source-track order for simultaneous events, independent track running status, channel events, metadata, tempo changes and complete original SysEx data in the converted file. It expands running status into explicit statuses, replaces nonfinal track EOT with harmless empty sequencer-specific meta events to retain timing, and writes one final EOT. Output may be larger than the input. Playback still uses existing restricted SysEx policy (GM1/GM2 System On, GM System Off, broadcast Master Volume/Fine Tuning and admitted Roland GS DT1; other SysEx skipped) and skips non-tempo metadata, including SMPTE offset. No Format 2 or SMPTE division. Fixed 6-byte SMF header, max 16 tracks, 16-bit per-event VLQ delta/length (0–65535), 32-bit absolute ticks. SD mode accepts input and output each up to 65,535 bytes; larger files require PC conversion. Format 0 direct streaming remains 32-bit track length. The existing clock frame maximum of 127 MIDI payload bytes per 25/30 Hz interval remains; dense groups can abort.

## Playback dashboard (v0.5)

The 64×16 screen retains all 16 channel program, bank and peak velocity fields. The original selected FAT basename, original SMF format (0/1), original track count, chosen mode (2–9), RS-232 baud, selected 25/30 Hz system tick frequency, MIDI Clock ON/OFF, source (native FreHD, converted RAM, or converted /GMIDOUT.MID), PPQN and 31250 baud MIDI OUT appear on the main playback screen. The original song filename is retained when playing the converted SD file; the source row identifies the actual playback file. The mode and baud labels describe the selected configuration, not hardware readback. The settings are drawn once before timing starts; no additional per-note or tick rendering. The end status changes the help row without clearing file details.

Example (illustrative):

```text
TRS-80 MODEL III GMIDI V0.5 - GENERAL MIDI
FILE: ALLENTWN.MID FORMAT: 1 TRACKS: 07
CH   PRG     BANK     PEAK      CH   PRG     BANK     PEAK
01   ---     ---      000       09   ---     ---      000
02   071     000      093       10   ---     ---      000
03   057     000      085       11   ---     ---      000
04   025     000      081       12   ---     ---      000
05   053     000      097       13   ---     ---      000
06   032     000      075       14   ---     ---      000
07   ---     ---      000       15   ---     ---      000
08   ---     ---      000       16   ---     ---      000
MODE 6 FRAMED CLOCK   RS-232 9600   25HZ  CLOCK ON
SOURCE: RAM - CONVERTED FORMAT 1 TO 0
PPQN: 00096   MIDI OUT: 31250 BAUD   16 CHANNELS
PLAYING - CLEAR: FILE LIST  BREAK: EXIT
```

The v0.5 dashboard increased the CMD file by 835 bytes relative to v0.4; v0.6 adds another 50 bytes. The RAM arena now starts at 877Fh. Actual free RAM is still checked before conversion. The previous v0.4 build remains available at commit 13b8b31df5853c7bd9b26e0068dcb5f396a3f6c1.

## General MIDI Level 2 and Roland GAIA SH-01 (v0.6)

GM2 is a MIDI 1.0 sound mapping, not a distinct SMF file format or MIDI 2.0 UMP. Format 0 and Format 1 paths remain unchanged. The player passes all channel messages, including Bank Select MSB/LSB, Program Change, RPN/NRPN, effect sends, drums and pitch bend, without remapping. The receiver determines which parameters and sounds are implemented.

The validated complete F0 SysEx whitelist now admits GM1 On (F0 7E dev 09 01 F7), GM Off (F0 7E dev 09 02 F7), GM2 On (F0 7E dev 09 03 F7), broadcast Master Volume (F0 7F 7F 04 01 ll mm F7), and broadcast Master Fine Tuning (F0 7F 7F 04 03 ll mm F7), in addition to the existing restricted checksum-validated Roland GS DT1 subset. Seven-bit interior data, exact universal message lengths and terminator checked. Existing two nominal tick SysEx processing gap retained. No arbitrary GAIA patch writes, unsupported universal messages or MIDI 2.0 packets. No automatic GM2 injection: files must carry their own initialisation or the receiver must already be configured. CLEAR still sends GM1 On via existing Nano v0.4 firmware; subsequent GM2 files with their own GM2 On restore GM2 mode.

For GAIA SH-01: the multitimbral PCM generator supports GM2 mapping. The selected native synth RX/TX channel is unavailable for GM2 selection; choose a channel unused by the song (e.g. 16 if unused), keep GM parts enabled, enable reception of program and bank changes, and choose MIDI clock source if external sync is desired. If all 16 channels are in use, the manual's unused-channel workaround cannot guarantee the intended sound on every part. The output-only interface cannot detect receiver model or read its state. GAIA-specific patch parameters are not remapped or written. See Roland [MIDI implementation pp. 3–4](https://static.roland.com/assets/media/pdf/SH-01_MI.pdf), [owner's manual pp. 43, 52–53](https://static.roland.com/assets/media/pdf/SH-01_OM.pdf), and [GM parts switch](https://support.roland.com/hc/en-us/articles/201973589-GAIA-SH-01-How-to-Turn-Off-the-GM-Parts). Physical GAIA/SC-55 compatibility is not yet tested; the SC-55 should continue to use GM1/GS material rather than GM2.

24 new path/mode combinations passed: native Format 0, Format 1 RAM and Format 1 SD across modes 2–9. Explicit expected wire fixture verifies GM1/GM2/Off, banks 121/120, variation bank, effects/RPN, melodic and drum notes, volume/fine tuning, and filtering of unsupported/malformed messages. All prior regression cases passed. No Nano firmware or wiring changes.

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

The v0.4 Allentown results above are historical. In v0.5 all existing Format 0 and 18 conversion checks were rerun successfully, plus dashboard tests covering all eight modes, native Format 0, RAM and SD Format 1, selected original filename, original track count, PPQN and all 16 channel indicators. The optional Allentown-specific test was not rerun for this display-only revision. Physical LDOS/FreHD write/seek, actual memory availability, Nano output and audio remain unverified. See [TESTS.txt](TESTS.txt). Older GMIDI v0.3 remains at commit a05d580851ae09402115ad9cfcf2238b4bcf998d; other players unchanged.

## References and credits

- Frederic Vecoven, [FreHD project](https://www.vecoven.com/trs80/trs80.html), [FreHDv1 source](https://github.com/fvecoven/FreHDv1).
- [FreHD auxiliary file protocol implementation](https://github.com/fvecoven/FreHDv1/blob/7238011217a847c05849d4279f0f5003dde812c3/sw/trs_hard/trs_extra.c) — OPEN 03h, READ 04h, WRITE 05h, CLOSE 06h, SEEK 0Bh, one auxiliary file handle.
- Timothy Mann and Frederic Vecoven, [EXPORT2 reference](https://github.com/fvecoven/FreHDv1/blob/7238011217a847c05849d4279f0f5003dde812c3/sw/z80/utils/export2.z80) and [FatFS mode flags](https://github.com/fvecoven/FreHDv1/blob/7238011217a847c05849d4279f0f5003dde812c3/sw/trs_hard/FatFS/ff.h). Protocol references only; new merger and SD routines are project code, not a redistribution of upstream firmware.
- [LDOS 5.3.1 Model III SYS7 disassembly](https://www.trs-80.com/sub-disassem-dos-ldos-m3-sys07.htm) for HIGH$.
