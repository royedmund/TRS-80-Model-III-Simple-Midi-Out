# Pico 2 native DIN MIDI — experimental v0.5.1

Active development path: no USB host, no TinyUSB runtime or external MIDI USB adapter. USB remains available for BOOTSEL firmware loading. UART1 GP4 TX / GP5 RX is unchanged, UART0 GP0 debug at 115200. PIO0 uses two state machines for GP10 TX (pin 14) and GP11 RX (pin 15), 31250 baud 8N1, noninverted idle high.

Use a verified 3.3 V compatible MIDI IN/OUT module with an optically isolated input and compliant current-loop output, e.g. Adafruit MIDI FeatherWing (follow its schematic and pinout). GP10 connects to module MIDI TX logic input, GP11 to module MIDI RX logic output, 3.3 V supply and local GND as specified. No direct GPIO-to-DIN wiring; no 5 V on GPIO. MIDI IN pins 4/5 isolated from local ground; do not connect MIDI IN pin 2 to local ground. Verify jack numbering against connector datasheet. Detailed discrete schematic and BOM deferred until components chosen.

## Build on Windows 11

From repository root:
```powershell
cd .\Pico2\DIN\firmware
.\Build-PicoDin.ps1 -Baud 19200 -Clean
```
Output build-19200/PICODIN.uf2. Alternate -Baud 9600. Pico SDK 2.3.0 and same official tools; no external TinyUSB checkout required. Disconnect external VBUS before PC BOOTSEL connection. For DIN operation PC USB power alone or regulated external power, not both.

## Test sequence

First scope GP10 at 32 us/bit, idle high, startup scale. With verified MIDI OUT module and synth, verify startup audio, then use existing Pico2/USB/PICOUSB.CMD at F=19200 or D=9600. File protocol unchanged; the legacy directory name is retained for CMD compatibility. Native SMF parser and upload headers copied unchanged into standalone DIN firmware to avoid dependencies on retired USB directory.

MIDI IN: PIO receiver checks stop bit, buffers up to 1023 bytes, reports input bytes, lost events and framing errors over debug UART. New idle-only RS232 command 49h (ASCII I) returns exactly two bytes: 00 00 empty, 01 data-byte valid, 02 00 loss (flush buffered bytes and resynchronise MIDI parser). No unsolicited serial data, no mixing with upload or playback replies. Current CMD does not implement this poll; new host keyboard/monitor application required for end-to-end input. No MIDI THRU or simultaneous input forwarding during playback yet. FIFO loss counters are incidents, not exact lost-byte totals.

Experimental source only: not cross-compiled, no hardware test. Retain USB sources as historical fallback, no new development planned on them. Prior USB issue remains unresolved. Direct DIN throughput limited to 3125 wire bytes/sec; dense MIDI events can be late. No running-status output compression yet.
