# PICOUSB v0.4 — experimental native file player

**Build:** [Windows 11 firmware build procedure](firmware/BUILD-WINDOWS.md) · [PowerShell build script](firmware/Build-PicoNative.ps1).

Original SMF uploaded read-only from FreHD. 256 KiB arena, 64-track format 0/1 PPQN parser, tempo and scheduling on Pico. No temporary file or Z80 conversion. UART1 GP4 TX, GP5 RX, no CTS. LEKATO on native USB. Both directions of RS232 required. Select D=9600 or F=19200. CLEAR during playback returns to browser; BREAK exits. During upload CLEAR/BREAK aborts; wait four seconds before restarting.

Protocol inherited from PICOFILE: A5 handshake, length LE32 with CRC16 CCITT-FALSE, 42 blocks up to 128 bytes with CRC, ACK 06. Explicit block CRC NAK 16 retries same buffered block up to three attempts; lost ACK/timeout aborts, not blindly retried. No sequence numbers yet. 55 buffer usage, 50 play, 3F status, 18 cancel. No unsolicited replies. Three second heartbeat. Native USB event packets, bounded cleanup and selected GM/GS SysEx; arbitrary SysEx, format 2, SMPTE unsupported. MIDI IN is drained but not forwarded in file mode to avoid mixing with ACK. Use previous raw bridge for MIDI IN forwarding. No MIDI clock, pause/resume or tempo override yet. Source not yet cross-compiled or hardware tested.

Windows from this folder: python build.py PICOUSB; cd firmware; .\\Build-PicoNative.ps1 -Baud 19200. Import PICOUSB.CMD with IMPORT2. Flash firmware/build-19200/PICONATIVE.uf2. Keep v0.3 raw bridge and PICOTEST for diagnostics.

CMD binaries assembled and checked for record integrity; assembler also reproduced legacy PICOFILE.CMD byte for byte. Physical execution and USB firmware compilation pending. PICORAW.CMD is the earlier raw MIDI player (requires PICOSERIAL v0.3).

## PICONATIVE v0.4.1 diagnostics
After USB mount and cleanup, sends GM System On, piano program and a 600 ms C major chord. Wait until test ends before starting upload/playback. UART0 GP0 pin 1, GND pin 3, 115200 8N1, 3.3 V TTL adapter RX only. Reports every two seconds: accepted USB packets, TX callback bytes (not DIN delivery confirmation), queue rejection attempts, parsed events, note counts, late events (>10 ms), UART fault incidents and scheduler position. Conservative DIN-rate packet pacing; no drop on USB queue rejection. Idle command 54h requests another test (06 ACK or 15 busy); existing CMD unchanged. Startup test alters synthesizer GM state. Compilation and hardware testing pending. v0.4 file upload and validation reported working but silent playback.

## PICONATIVE v0.4.2 — USB regression isolation
The original PICOTEST and PICOSERIAL v0.3 sources use the same cable-0 packet API and default TinyUSB FIFO configuration as native firmware. Restore the PICOTEST startup sequence (single-channel CC120, piano, 14 notes ascending/descending; 500 ms mount delay, 240 ms notes, 60 ms gaps), no GM SysEx or 80-message cleanup at mount. Fast LED blink during test, solid after. Wait about 6 seconds before PICOUSB.CMD. Remove DIN pacing for this experiment, flush after each accepted packet. UART0 reports advertised cable counts, queued packets, flush-submitted bytes and TX callback count/bytes. TinyUSB 0.20.0 MIDI host callback does not expose the USB transfer result; these counters are not proof of DIN delivery. Correct the stale timestamp/unsigned underflow in the v0.4.1 stall watchdog, now time only actual continuous queue rejection. Same upload protocol and CMD; generic 15h error still shared, UART0 logs reason for queue stall. No firmware cross-build or physical test performed for v0.4.2. Original standalone test was reported both working and silent at different points; hardware/protocol regression remains unresolved.

### Hardware test checkpoint — 3 December 2026
- v0.4.2 compiled successfully at 19200 baud on Windows 11; UF2 75264 bytes, reported SHA256 970C0DDE07B38FE68C02412AB0EB4120D8C3F9D8A993CA6A1093C590D30E5A45.
- LEKATO works on Windows; OTG 5 V verified; scope shows complementary full-speed-like USB signals after correcting a probe ground. Packet integrity not established.
- Startup scale initially silent; later briefly audible with LEKATO OUT LED illuminated, not reproducible. Native SMF playback remains unverified. Original standalone firmware also reported intermittent results.
- Next: keep v0.4.2 and existing wiring; connect FT232 adapter RXD to GP0 physical pin 1, GND to pin 3, no power or TXD connection, 3.3 V logic. Capture UART0 at 115200 8N1 across cold starts, comparing queued, flushBytes, txCallbacks, txBytes, full and mount state. Then attempt CANYON.MID at 19200. No firmware change until evidence collected.

## Independent output experiments
[USB/DIN development guide](firmware/USB-DIN-DEVELOPMENT.md) — separate PIO DIN target and alternate TinyUSB builds; original USB configuration retained by default.
