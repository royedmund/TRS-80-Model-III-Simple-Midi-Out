# NANOMIDI v1.0 — Arduino Nano CTS-controlled player

The current Nano implementation is a dedicated, framed-only player for the TRS-80 Model III (48 KB, LDOS 5.3.1, FreHD). It uses the classic 5 V / 16 MHz ATmega328P Nano, not Nano Every, RP2040 or ESP32 variants. It is separate from PICOFILE v2.1 and PICOMIDI v1.1; neither Pico firmware nor executables are changed.

[Download NANOMIDI.CMD](NANOMIDI.CMD) — 10,195 bytes, 6000h–872Eh, entry 6000h. Requires [GMIDI_NANO v0.8 firmware](firmware/GMIDI_NANO/GMIDI_NANO.ino) and CTS wiring. Do not use the new firmware with old GMIDI RAW or legacy buffered modes. Original GMIDI v0.9 and [historical Nano v0.5 source](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/blob/cce99755e87808afae19b09674c9f48178f83193/player/gmidi/firmware/GMIDI_NANO/GMIDI_NANO.ino) remain available for one-way compatibility.

## Hardware

![Arduino Nano RS-232 CTS wiring](hardware/nano-rs232-cts.svg)

Use the wiring table below as the authoritative pin list. Verify the actual MAX3232 breakout pin labels; its unused T2IN must be tied to a valid logic level if not already terminated on the module. See the [MAX3232 datasheet](https://www.ti.com/lit/ds/symlink/max3232.pdf).

USB +5 V powers the classic Nano and a **5 V-compatible MAX3232 module**. Verify that the actual breakout accepts 5 V supply/logic and exposes both transmit drivers; if it is 3.3 V-only, use appropriate level conversion instead. Never connect RS-232 voltage to Nano pins.

| TRS-80 DB25 | MAX3232 | Nano |
|---|---|---|
| 2 TXD | R1IN (13) → R1OUT (12) | D10 NeoSWSerial RX |
| 5 CTS | T1OUT (14) ← T1IN (11) | D4 active-low software RTS |
| 7 GND | GND (15) | Common ground |
| — | VCC (16) | USB-derived Nano 5 V (compatible module only) |
| — | — | D4 to +5 V via 10k pull-up |

D11 is reserved by NeoSWSerial and not wired. DB25 pin 3 RXD and pin 4 RTS not connected; this is one-way host data and receiver-driven CTS, **not bidirectional acknowledgements**. D4 high pauses the host; MAX3232 inverts to negative RS-232 CTS. D4 low enables host transmission. P toggles the Model III E8 bit 7 polarity if needed. Use a 10k pull-up for reset; verify physical signal polarity before testing. A DB9 adapter may need different pin routing; verify continuity rather than assuming.

Nano D1 hardware TX at 31250 baud, through 220 ohms to MIDI DIN pin 5; +5 V via 220 ohms to DIN pin 4; source shield ground to DIN pin 2; DIN pins 1 and 3 unconnected. Original direct TX driver retained; verify output current and connector orientation with a proper test load. USB upload uses hardware serial, so disconnect MIDI equipment when programming. No MIDI IN. No Pico or MidiMuso wiring changes.

## Playback

Import NANOMIDI.CMD as NANOMIDI/CMD and run NANOMIDI. Select a file from the FreHD browser. ENTER remembers the mode (initial 6). F/G/H select file-controlled/GM1/GM2 initialisation. P toggles CTS polarity. Select 6/7 for 9600 at 25/30 Hz, or 8/9 for 19200 at 25/30 Hz; choose correct LDOS tick rate and matching firmware. CLEAR returns to current directory; BREAK exits; natural EOF returns to list. Format 0 streaming and Format 1 RAM/SD conversion, dashboard and validated SysEx support are preserved (see [file limits](../Shared/GMIDI-LEGACY.md#file-handling-and-limitations)). Frame payload max 127 bytes. No native SMF upload on Nano, no CRC or return-data channel. Use PICOFILE for native file processing.

## Flow control and cleanup

Host checks EA bit 6 and E8 bit 7 before every transmitted byte, including FE/FC and final frames. Wait is bounded by 100 LDOS ticks or a 65536-iteration fallback, whichever expires first. CLEAR/BREAK checked while blocked except during cleanup; timeout exits or returns to directory if CLEAR requested. No CTS bypass. If abort cannot reach Nano, the two-second stalled-stream watchdog is the fallback after intentional pause clears.

Nano uses a 255-byte usable RX ring and a 512-byte playback queue. ISR asserts RTS at RX >=192; foreground resumes at <=64. At record boundaries with a complete playable group, pause at queue >=256 or >=6 groups; resume at <=128 and <=3 groups. Partial records can complete (ring threshold still applies); this avoids waiting for a frame that has not yet arrived. Reset/cleanup pauses incoming data; all-channel All Sound Off, pedal release and All Notes Off replace the 256-byte held-note bitmap. FE/FC and normal EOF silence receiver without GM mapping reset; cleanup may cut tails. Intentional pauses do not trigger the stream timeout. Overflow/malformed framing fails closed and requires new FE reset. No raw, old FD/F9 transport, software-serial fallback or per-note tracking in active v0.8 firmware.

## Build firmware

Download both [GMIDI_NANO.ino](firmware/GMIDI_NANO/GMIDI_NANO.ino) and [flow.hpp](firmware/GMIDI_NANO/flow.hpp) into the same `GMIDI_NANO` sketch folder. Do not save the header with a `.txt` extension.

Arduino IDE: install Arduino AVR Boards 1.8.6, NeoSWSerial 3.0.5 (SlashDevin), open GMIDI_NANO.ino, select Arduino Nano and ATmega328P processor matching your bootloader. Default HOST_BAUD 9600; for 19200 change the define or compile with CLI. D10 RX, D1 MIDI TX and D4 RTS fixed. Disconnect MIDI during upload. Use Old Bootloader only if your actual board needs it (changes upload settings, not runtime protocol).

Arduino CLI:
```sh
arduino-cli core update-index
arduino-cli core install arduino:avr@1.8.6
arduino-cli lib install NeoSWSerial@3.0.5
cd player/gmidi
arduino-cli compile --fqbn arduino:avr:nano:cpu=atmega328 --build-property "compiler.cpp.extra_flags=-DHOST_BAUD=9600UL" --output-dir nano-build firmware/GMIDI_NANO
```
Use 19200UL for second profile. [Nano CI workflow](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/workflows/nano.yml) builds both HEX files, validates the Z80 binary and packages checksums. Use a successful artifact. To rebuild host: python build_nano.py; python build.py NANOMIDI; node test_nano.js.

## Validation status

31 Z80/FreHD mock cases passed: exact framed bytes and tick counts versus original GMIDI for four demos across both baud rates and tick rates, including Format 1 RAM and SD paths; CTS pause/resume, stuck CTS, frozen clock, polarity, BREAK/CLEAR while blocked and restart. CMD is 201 bytes smaller (1.9%); simulated instruction counts are slightly higher due to required CTS polling, not a measured speed improvement. Nano removes the 256-byte held-note bitmap and obsolete transport/fallback logic. AVR cross-build and flow-gate regression are checked by CI; physical RTS/CTS, NeoSWSerial receive timing and MIDI playback are unverified.

## Nano v0.7 optimisation (pending validation)

Same wire protocol, pinout and NANOMIDI v1.0 executable. Skip redundant tempo rescaling when tempo is unchanged; evaluate foreground flow gate at record boundaries and every eight received bytes while retaining interrupt-side high-water pause. Assert RTS immediately on RX overflow. No new performance measurements or physical tests yet. Existing v0.6 regression results are historical; check the new CI run before flashing.

## Nano v0.8 and corrected schematic

The decoder now pauses at complete record boundaries when a playable group exists and the playback queue contains at least 256 bytes. The wire protocol and existing NANOMIDI.CMD are unchanged. The updated schematic is a module-level design with the standard 16-pin MAX3232 IC pin numbers in parentheses; use actual breakout labels. Unused T2IN (10) is tied low if not terminated on the module. The charge pump and bypass capacitors are part of the chosen module. Verify pin numbering and CTS polarity before connecting hardware. No new electrical or firmware build validation is claimed.
