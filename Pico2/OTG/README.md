# PICOOTG v0.2.1 — independent RP2350 native USB MIDI host

Two firmware targets share the same polled register driver derived from Dave Robins' MIT-licensed [usbmsc](https://github.com/evaderkrub/usbmsc/tree/13ad9c4671186c3cc94f2ac5fa1ae935324d3607). See firmware/LICENSE-usbmsc. No TinyUSB linkage. PICODIN remains unchanged.

## Build on Windows 11

```powershell
cd D:\Downloads\TRS-80-Model-III-Simple-Midi-Out
git pull --ff-only origin main
cd .\Pico2\OTG\firmware
.\Build-PicoOTG.ps1 -Target Both -Baud 19200 -Clean
```
Outputs build-19200/PICOOTGTEST.uf2 and build-19200/PICOOTG.uf2. Use -Target Test or Player to build individually. -Baud 9600 selects alternative serial speed for player only. SDK 2.3.0, official Windows tools. No external TinyUSB checkout.

## First test
FT232 RXD to GP0 pin 1, common GND pin 3, 3.3 V logic; no TXD or power. UART0 115200 8N1. Disconnect external VBUS and OTG before BOOTSEL flashing from PC. Disconnect PC before restoring OTG and external regulated 5 V. Flash TEST first. Device/config descriptor dump, endpoint discovery and C-major scale with per-transfer diagnostics. Repeat by unplug/replug. No TRS-80 needed. Verify complete audible scale repeatedly before proceeding.

## Player
Flash PICOOTG.uf2 only after standalone success. UART1 GP4 TX pin 6, GP5 RX pin 7 through existing MAX3232, 8N1 no CTS. LED solid after enumeration and 500 ms settling; no startup controller burst. Import MIDIPLAY/MIDIPLAY.CMD via FreHD IMPORT2. Enter defaults 19200, D=9600, F=19200. Select GM1 Format 0/1 file <=256 KiB, max 64 tracks, PPQN. Original file bytes uploaded with CRC16, 128-byte blocks, existing ACK/NAK protocol unchanged. Pico validates and schedules events with microsecond resolution. Automatic GM1 System On followed by 100 ms delay; all channel messages preserved. Only complete GM1 reset and selected universal volume/balance SysEx supported; others skipped and counted. GM Off, GM2, GS and split SysEx not forwarded. No certification claim. CLEAR returns to list during playback, BREAK exits. Wait for LED solid before starting next file.

Single-buffered USB OUT; one event per main-loop pass. On ambiguous USB transfer failure abort, report fault, require disconnect/reconnect; synth panic may be required if notes stick. No automatic replay. At normal end releases pedals and sends All Notes Off on all channels, allowing release tails where the synthesizer supports them; cancellation or fault uses emergency cleanup if the USB link is still usable. UART1 watchdog 3 s; no unsolicited replies. USB input endpoint discovery only, no IN polling or TRS-80 recording yet. No hubs, alternate settings or MIDI 2.0. No simultaneous DIN/USB output. Player source is experimental; not cross-compiled or hardware verified. Test first, do not assume USB faults solved.

Descriptor test source: `cc -std=c11 -Wall -Wextra midi_desc.c test_midi_desc.c -o test_midi_desc` then run. 

## 3 December 2026 hardware checkpoint
PICOOTGTEST and PICOOTG v0.2 compiled on Windows 11 (42496 and 55808-byte UF2 respectively). Standalone log: VID 3971 PID 752d, EP0 64, bulk OUT 01/IN 81 both 8-byte MPS, 32 successful transfers, zero errors. Audible playback not yet confirmed in this log. Player v0.2 reported USB=0 state=15 packets=1 errors=1 cleanup=80 before upload; exact transfer error not captured. v0.2.1 removes initial 80-message burst, adds startup/settling delays and 1 ms minimum gap after successful USB OUT, logs UART1 A5 and RX counts/errors. Serial handshake failure may be independent. USB driver and standalone test unchanged. Rebuild player only and capture full boot log, then run MIDIPLAY. No cross-build or hardware validation of v0.2.1 yet.

### v0.2.2 connection diagnostic
v0.2.1 log: no USB full-speed detection; A5 received and rejection 15 issued; two subsequent UART RX errors. Return serial path not yet confirmed. v0.2.2 starts debounce at first detected full-speed, samples speed once per loop, logs speed changes and raw SIE status periodically, blinks LED while awaiting connection. No changes to USB transfer driver, test or CMD. Check OTG adapter and regulated VBUS, reconnect LEKATO, compare standalone test on identical setup if still no speed detection. Source only, untested.

## Working hardware baseline (3 December 2026)
[Hardware checkpoint and reproducible v0.2.1 build](WORKING-BASELINE.md). Audible playback reported after a TRS-80 power cycle. Keep v0.2.1 installed; v0.2.2 on main is diagnostic development, not the verified playback version.
