# Hardware checkpoint — 3 December 2026, 12:30 AEDT

**First reported audible end-to-end GM1 playback without TinyUSB.**

Known-working firmware source: [PICOOTG v0.2.1](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/tree/ae6361a34757640a0dcb02b7a6b5eaa8aa7cbff4/Pico2/OTG/firmware). MIDIPLAY v1.0 with revised 128-byte load records (commit 59244a9). Model III / LDOS / FreHD, 19200 baud 8N1, MAX3232, Pico 2, native USB OTG, LEKATO, Roland SC-55. User reported playback after power-cycling the TRS-80; cause of earlier intermittent USB detection remains unknown. v0.2.2 remains experimental, not tested in this successful run. Keep installed v0.2.1 UF2.

## Successful capture
- VID 3971 PID 752d; EP0 64 bytes; MIDI interface 1; OUT 01 and IN 81, both 8-byte MPS; one cable each.
- USB configured, 500 ms settling, no startup burst; ready=1.
- UART1 A5 -> 06.
- 23,165 bytes uploaded; uartRx=23,722, handshakes=1, uartFault=0.
- USB=1 state=10 used=23165 events=127 late=49 skipped=0 packets=105 errors=0 cleanup=80 ready=1.
- User reported audible playback and supplied a demonstration video. Full-song completion and audio timing not independently verified. Video not added to repository.
- Approximate payload throughput from two-second reports: (22902-940)/14 = 1569 B/s, 81.7% of nominal 1920 B/s.

## Reproduce baseline without changing main
```powershell
git fetch origin
git worktree add --detach ..\TRS80-MIDI-working-v021 ae6361a34757640a0dcb02b7a6b5eaa8aa7cbff4
cd ..\TRS80-MIDI-working-v021\Pico2\OTG\firmware
.\Build-PicoOTG.ps1 -Target Player -Baud 19200 -Clean
```
Keep the existing known-working UF2 separately; no hash for v0.2.1 was supplied. Earlier v0.2 build hashes do not identify this firmware.

Next: verify complete song and repeated cold starts, collect end-of-song counters, investigate late events before optimizing pacing or batching. No firmware changes in this documentation checkpoint.
