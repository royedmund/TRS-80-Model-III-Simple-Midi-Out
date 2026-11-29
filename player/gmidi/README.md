# GMIDI v0.2 — General MIDI player (short command name)

GMIDI/CMD is the short-name build of the optimised GMMIDI v0.2. It differs only in four fixed-width interface strings; the Z80 playback engine and data layout are unchanged. Original GMMIDI/CMD remains available.

Import GMIDI.CMD into LDOS 5.3.1 in binary mode as GMIDI/CMD. Run `GMIDI` and select a Format 0 MIDI file from the FreHD SD card. Same existing Nano/MAX3232 D10/D1 wiring.

| Keys | Host baud | Mode |
| --- | --- | --- |
| 2/3 | 9600 | Raw MIDI, 25/30 Hz |
| 4/5 | 9600 | Legacy buffered, 25/30 Hz |
| 6/7 | 9600 | Framed MIDI Clock, 25/30 Hz |
| 8/9 | 19200 | Experimental fast MIDI Clock, 25/30 Hz |

Use the matching [Nano firmware](../gmmidi/firmware/GMMIDI_NANO/GMMIDI_NANO.ino). Default framed lead 80 ms; 19200 requires changing HOST_BAUD and reflashing before selecting 8/9. No baud autodetection. See [full GMMIDI instructions and limitations](../gmmidi/README.md). CLEAR returns to the directory and BREAK exits to LDOS. All 16 channels remain visible, with original instrument, bank and velocity display. No musical instrument remapping.

Build: `python build.py`; test: `node test_gmidi.js`. The renamed binary passed the existing Z80 mock regression suite including both demos, the GM semantic-stream tests, clock modes, baud register checks, dashboard and CLEAR/BREAK. Hardware and actual AVR timing remain unverified.

## Rebuild verification — 29 November 2026

GMIDI.CMD was independently reassembled from the published GMIDI.ASM using the two-pass instruction encoding and LDOS CMD record layout. Both executable and symbol map matched the published files exactly. Size: 6,233 bytes; load 6000h–77F0h; entry 6000h. Executable Git blob: `6945e5e7c75cc3d42f9786fefc7dc23800137843`. No binary or source changes were required. The owner also confirmed successful Arduino IDE compilation of the new Nano firmware after installing NeoSWSerial. Upload, physical playback, serial reliability and latency are not yet confirmed.
