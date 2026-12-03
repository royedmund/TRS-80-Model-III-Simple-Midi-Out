# MIDITRAK v0.2 — pattern editor prototype

TRS-80 Model III, 48 KB, LDOS 5.3.1. Separate application, existing MIDIPLAY and PICOOTG unchanged. One 32-row pattern, four monophonic channels (GM 1, 2, 3, 10), fixed velocity 96, 16th-note grid, 100/120/150 BPM. Starts with an editable original demo pattern. I opens the FreHD MIDI import browser. Program numbers displayed in hexadecimal (00–7F, GM instrument numbers 1–128). No native project save/load, arrangement, MIDI export to disk, live preview, per-cell velocity or effects yet. Edits are lost on exit.

## Install
Copy MIDITRAK.CMD to FreHD SD and IMPORT2 MIDITRAK.CMD MIDITRAK/CMD. Run MIDITRAK. Wait for PICOOTG ready LED. Default 19200 8N1, K toggles 9600.

| Key | Action |
|---|---|
| 1–4 | Select channel (1,2,3,10); resets entry octave C4 or C2 for drums |
| 5/6 | Previous/next row, wraps |
| 7/8 | Lower/raise entry octave |
| 9/0 | Previous/next GM program (not drums) |
| Z S X D C V G B H N J M | C C# D D# E F F# G G# A A# B |
| Space | Delete cell and advance |
| I | Import MIDI file from FreHD |
| T | Cycle tempo |
| K | Toggle baud |
| P | Generate and upload SMF, play once |
| CLEAR/BREAK | Cancel playback; BREAK at editor exits |
| L/R | Reload original demo / erase pattern immediately |
| Q | Exit |

Screen shows eight rows and follows selected row. Row numbers and program values are hex. Note entry advances one row. Channel 10 C2=kick, D2=snare, F#2=closed hi-hat. Program changes affect the entire channel. Playback ends with a prompt; wait for Pico ready LED before replay. On serial error wait at least four seconds before retry.

## Build
Python 3: `python build.py`. CMD load 6000h–799Fh, 6772 bytes, 128-byte LDOS load records. SMF generated in RAM with tempo and program changes and explicit Note On/Off, 96 PPQN, format 0. Empty text meta events maintain timing on rest rows. Maximum generated SMF 1194 bytes (1536 reserved). Same A5/CRC16/128-byte stop-and-wait protocol as MIDIPLAY; only CRC NAK retried. No FreHD writes. CMD packaging checked. Actual Z80 MIDI generation exercised in an instruction-subset emulator for demo, empty and full patterns: verified SMF header, length, end marker, paired notes and 768-tick duration. ROM keyboard/display and UART hardware not emulated; v0.1 demo playback reported working on Model III. v0.2 import hardware test pending.

## MIDI import (v0.2)
I opens FreHD browser; 1–9 select, N next, R restart, U parent, CLEAR/BREAK cancel. Read-only SMF Format 0/1, 1–64 tracks, file up to 65535 bytes, PPQN divisible by 4, standard six-byte header, track/event lengths and VLQ values up to 65535. Running status supported. Extracts first 32 sixteenth-note rows (two 4/4 bars), floor quantization, fixed source channels 1,2,3,10; first note in a cell wins, note zero skipped. First program change within window per melodic channel, otherwise program 0. Uses current tracker tempo, fixed velocity 96 and one-row notes; ignores original durations, controllers, tempo changes, SysEx and other channels. This is a deliberately lossy editable excerpt, not full song playback. Whole file parsed before staging committed; invalid/cancelled imports preserve pattern. Original file unchanged. Use MIDIPLAY for faithful complete song playback. All TRS-80 filenames are 8.3. Import parser tested by executing compiled Z80 instructions with mocked file-byte reads: SKYLINE, AFT-HOUR, HORIZON, MOONLIT, Format 0 running status, truncated file rejected. Actual FreHD port I/O, keyboard and display remain untested in v0.2.
