# GMIDI v0.3 — General MIDI player

Native Z80 player for TRS-80 Model III / LDOS with FreHD SD card. Import [GMIDI.CMD](GMIDI.CMD) in binary mode as GMIDI/CMD, then run GMIDI. 6295 bytes, load 6000h–782Eh, entry 6000h. Format 0 PPQN MIDI files. Original instruments and musical messages preserved, all 16 channel display retained.

## Required matching firmware

Upload [GMIDI Nano v0.4](firmware/GMIDI_NANO/GMIDI_NANO.ino). Existing Nano/MAX3232 D10 RX/D1 MIDI OUT hardware, NeoSWSerial library. The new CLEAR command requires this firmware; do not use the older firmware with GMIDI v0.3. Older GMMIDI v0.2 and Nano v0.3 remain available separately.

| Keys | Host baud | Mode |
| --- | --- | --- |
| 2/3 | 9600 | Raw MIDI, 25/30 Hz |
| 4/5 | 9600 | Legacy buffered, 25/30 Hz |
| 6/7 | 9600 | Framed MIDI Clock, 25/30 Hz |
| 8/9 | 19200 | Experimental fast MIDI Clock, 25/30 Hz |

Default framed lead 80 ms. Host baud is fixed in Nano firmware: match menu mode to uploaded firmware. No autobaud. Menu N/n (next page), R/r (restart list), U/u (parent directory) are case-insensitive.

## CLEAR and BREAK

During playback, CLEAR sends private host transport byte FE (not sent to synth), purges queued music, stops active MIDI Clock, closes any open SysEx, releases sustain and sends All Sound Off and All Notes Off on all 16 channels, then transmits GM System On (F0 7E 7F 09 01 F7). Nano flushes hardware UART and waits at least 100 ms after the last byte. Default firmware resets all playback/parser/clock/note state and discards stale RX. True watchdog reboot is optional: set CLEAR_WATCHDOG_REBOOT=1 only with verified watchdog-safe Optiboot; older Nano bootloaders can enter an endless watchdog reset loop. Host waits 150 LDOS ticks (5s at 30Hz, 6s at 25Hz), then reopens same directory. CLEAR before playback returns to browser without reset (UART mode not yet selected); CLEAR in browser ignored. BREAK wins if both pressed, and exits without GM reset; normal end of track retains existing cleanup. Non-GM synths may ignore GM System On; patch preservation is intentionally not guaranteed after CLEAR. No patch writes to persistent memory. One-way interface has no reboot acknowledgement; host wait is conservative, not verified on hardware.

Build: python build.py. Test: node test_gmidi.js. See TESTS.txt. Prior v0.2 build: commit 15a081ce40ffce384acff5852fcb9bfaafcd93de.

## Validation

Z80/FreHD mock regression passed original playback tests plus case-insensitive commands and CLEAR in all 8 modes. Exact v0.4 firmware blob compiled under desktop C++ with mocks at both baud rates and both RX libraries; 38 meaningful checks passed (40 invocations, two fallback ring tests are no-ops). GM reset payload/order, stop, queue purge, 100ms simulated delay, SysEx closure and restart passed. AVR compilation and physical reset/reboot/audio not verified. See [firmware instructions](firmware/GMIDI_NANO/README.md).
