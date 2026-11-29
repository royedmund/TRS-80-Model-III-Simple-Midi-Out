# PICOFILE v2.1 — native-file player (experimental)

[Download PICOFILE.CMD](PICOFILE.CMD) (3089 bytes, 6000h–6BDCh, entry 6000h). Import as PICOFILE/CMD in binary mode. Requires picomidi_native_9600.uf2 or picomidi_native_19200.uf2 and [CTS + return-data wiring](../../hardware/pico2-bidirectional.md). Legacy GMIDI and burst PICOMIDI remain available.

Original SMF uploaded from FreHD into 256 KiB Pico SRAM. Pico validates and merges up to 64 tracks on the fly (Format 0/1, PPQN, four-byte VLQs, independent running status, tempo changes, rational microsecond scheduling). No Z80 MIDI parsing, no temporary SD file, no LDOS 25/30Hz musical quantisation. Trailing zero padding accepted. Format 2, SMPTE division, arbitrary extra chunks and files over 256 KiB rejected. Complete GM1/GM2/Off, broadcast master volume/fine tuning and restricted GS DT1 SysEx pass; others skipped. GM reset adds 50 ms guard. 24 PPQN MIDI Clock generated locally. Explicit channel status bytes; DIN rate still limits dense events. Stop/EOF silences all channels and may cut tails.

Select file, ENTER remembers baud (initial 9600), D 9600 or F 19200 (match UF2); P toggles CTS polarity. Progress dot every 16 blocks and file arena percentage at upload completion. Host polls playback every five LDOS ticks; CLEAR during playback cancels and returns to list, BREAK exits. During upload CLEAR/BREAK exits; wait four seconds before retry. No forced GM initialization or 16-channel dashboard yet. Complete upload before playback. Link/CRC errors abort, no automatic retry. Three-second heartbeat watchdog silences playback if host disappears.

## Protocol
- A5 hello, reply 06; four-byte LE size + BE CRC16, reply 06.
- 42 + up to 128 original bytes + BE CRC16, reply 06. CRC-16/CCITT-FALSE (1021h, FFFFh). Last block length implicit.
- 55 query at block boundary/ready, reply 80h + integer percent used.
- 50 play after complete upload, reply 10 playing or 15 invalid.
- 3F status poll, reply 10 playing, 11 complete, 12 cancelled, 15 invalid/fault, 17 timeout.
- 18 cancel at block boundary or playing; 16 CRC failure, 17 invalid size/timeout. No unsolicited replies. RX ring pause at 3072, resume at 1024 bytes.

In v2.0, 13 Z80 mock cases passed, including four demos at both rates, exact file bytes, CRC rejection, no ACK, inverted CTS and paused CTS. Desktop parser tests and comparisons with local Allentown, She's Got a Way and GAIA demo matched channel events and rational timestamps; commercial files not distributed. Physical playback, CTS polarity and actual UART timing remain unverified. Do not mix native and burst firmware/executables.

In the previous v2.0 package, all four RP2350 firmware profiles compiled, passed UF2 structural validation and were packaged successfully with the CMD files and SHA-256 checksums in [build 46267995254](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46267995254). [Download firmware package (GitHub sign-in may be required)](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46267995254/artifacts/15311924658). The workflow also reproduced all three Z80 CMD files and passed 87 GMIDI, 36 PICOMIDI and 13 PICOFILE mock checks, 23 Pico engine/flow cases and native parser/upload tests. Hardware playback, CTS polarity and actual MIDI timing remain unverified. For later builds see [Actions](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions).

The previous UF2s remain compatible with v2.1, but use the updated CMD from this branch. [Windows 11 firmware build instructions](firmware/GMIDI_PICO2/WINDOWS11.md).

Build: python build.py PICOFILE; node test_picofile.js. Desktop C++ test: g++ -std=c++17 -O2 -Wall -Wextra test_native.cpp -o test-native; ./test-native. [Actions](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions) builds four UF2 profiles and checks structure.

## PICOFILE v2.1 optimisation

The CMD is 3,089 bytes (load 6000h–6BDCh, entry 6000h). Register-only CRC-16 uses an algebraic update instead of eight polynomial iterations per byte; the fast CTS/UART-ready path avoids timeout setup. FreHD refill shares the byte extraction path and remaining length reuses the file-size field. ENTER remembers the last baud, D/F explicitly select it, and P displays the actual CTS polarity. Files shorter than 14 bytes are rejected before transfer. BREAK remains responsive when CTS blocks upload; cancellation response is checked.

25 restricted Z80 mock checks passed (13 original plus 12 boundary, invalid-size and blocked-key tests). Comparing against v2.0, the mock executed approximately 30–35% fewer instructions on representative transfers, with identical serial bytes. These counts are not physical speed measurements. The CMD grew 48 bytes to accommodate added checks and controls. Actual throughput remains limited by the UART. No native protocol changes; previously built native UF2s remain compatible.
