# PICOUSB v0.4 — experimental native file player

Original SMF uploaded read-only from FreHD. 256 KiB arena, 64-track format 0/1 PPQN parser, tempo and scheduling on Pico. No temporary file or Z80 conversion. UART1 GP4 TX, GP5 RX, no CTS. LEKATO on native USB. Both directions of RS232 required. Select D=9600 or F=19200. CLEAR during playback returns to browser; BREAK exits. During upload CLEAR/BREAK aborts; wait four seconds before restarting.

Protocol inherited from PICOFILE: A5 handshake, length LE32 with CRC16 CCITT-FALSE, 42 blocks up to 128 bytes with CRC, ACK 06. Explicit block CRC NAK 16 retries same buffered block up to three attempts; lost ACK/timeout aborts, not blindly retried. No sequence numbers yet. 55 buffer usage, 50 play, 3F status, 18 cancel. No unsolicited replies. Three second heartbeat. Native USB event packets, bounded cleanup and selected GM/GS SysEx; arbitrary SysEx, format 2, SMPTE unsupported. MIDI IN is drained but not forwarded in file mode to avoid mixing with ACK. Use previous raw bridge for MIDI IN forwarding. No MIDI clock, pause/resume or tempo override yet. Source not yet cross-compiled or hardware tested.

Windows from this folder: python build.py PICOUSB; cd firmware; .\\Build-PicoNative.ps1 -Baud 19200. Import PICOUSB.CMD with IMPORT2. Flash firmware/build-19200/PICONATIVE.uf2. Keep v0.3 raw bridge and PICOTEST for diagnostics.

CMD binaries assembled and checked for record integrity; assembler also reproduced legacy PICOFILE.CMD byte for byte. Physical execution and USB firmware compilation pending. PICORAW.CMD is the earlier raw MIDI player (requires PICOSERIAL v0.3).
