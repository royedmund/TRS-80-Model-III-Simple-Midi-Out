# One-way raw MIDI bridge with flow control

NodeMCU-32S, MAX3232CPE, BC547. Arduino IDE board NodeMCU-32S. No external MIDI library.
Upload GMIDI_ESP32_FLOW/GMIDI_ESP32_FLOW.ino. Host sends raw MIDI bytes at 9600 8N1; ESP32 retransmits at 31250 8N1 inverted on GPIO25. This is NOT the native file upload protocol and cannot be used with ESP32MID.CMD. The companion MIDIPLAY.CMD parses MIDI files and schedules notes on the TRS-80.

| TRS-80 DB25 | MAX3232 | ESP32 |
|---|---|---|
| 2 TXD | 13 R1IN / 12 R1OUT | GPIO34 |
| 5 CTS | 7 T2OUT / 10 T2IN | GPIO26 |
| 7 GND | 15 GND | GND |

GPIO26 LOW permits transmission; HIGH pauses. Optional 10k pull-up to 3.3V on GPIO26 during reset. GPIO17 and GPIO35 need no external connection. Retain the existing MAX3232 charge pump and BC547 MIDI circuit.

Host must poll EA bit 6 (TX ready) and E8 bit 7 (CTS, verify polarity) before every byte. Open USB Serial Monitor at 115200: P pauses host, R resumes; buffered data still drains. At 9600 baud the output is faster than input, so manual pause is useful to test CTS. Resume before BREAK cleanup. Basic scale playback and active-low CTS status were confirmed on the physical Model III by the project owner; the full SD player remains experimental. No native SMF parser or acknowledgements in this bridge.

## MIDIPLAY v1.0 — FreHD SD player

Use the existing GMIDI_ESP32_FLOW sketch (no reflash needed if already running it) and MIDIPLAY.CMD. Import with `IMPORT2 MIDIPLAY.CMD MIDIPLAY/CMD` and run MIDIPLAY. Select a .MID file (1–9, N next, R restart, U parent); choose F file init, G GM1 or H GM2; ENTER defaults to 25 Hz, 7 selects 30 Hz. CLEAR returns to the browser; BREAK exits. Natural EOF returns to the browser. CTS E8 bit 7 defaults LOW (confirmed by scale test); P in the host menu toggles polarity. Only 9600 baud is supported by this bridge. USB P/R pause/resume remains available in firmware.

Format 0 streams from SD; Format 1 (up to 16 tracks) uses existing RAM or explicitly approved create-new SD conversion to /GMIDOUT.MID, with inherited 16-bit conversion limits. PPQN only, 16-bit event VLQs, selected GM/GS SysEx, 16-channel display and running status. No private framing, MIDI clock generation, CRC, or native file upload. Timing resolution is 25/30 Hz; dense files can be limited by 9600 baud (~960 bytes/s). Timeout returns to LDOS; a blocked link may prevent cleanup, so use synth panic if notes stick. Full playback, conversion and pause/resume remain to be hardware tested. CMD record layout and CTS default verified in build; not emulator tested.

Build with `python3 build.py MIDIPLAY` in this folder. Source adapted from Nano/NANOMIDI.ASM (MIT), with original FreHD credits retained.
