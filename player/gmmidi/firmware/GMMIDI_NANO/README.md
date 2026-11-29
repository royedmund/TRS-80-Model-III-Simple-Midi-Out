# GMMIDI Nano low-latency bridge v0.3 (experimental)

No hardware or wiring changes: classic 5 V/16 MHz ATmega328P Nano, MAX3232 logic output to D10, D1 hardware MIDI TX at 31250, common ground; D11 unused. Existing original and MIDICLOCK firmware remain available.

Install **NeoSWSerial** by SlashDevin via Arduino IDE Library Manager (https://github.com/SlashDevin/NeoSWSerial). Its RX callback runs in interrupt context and only enqueues the byte in a 256-byte ring (255 usable). Standard SoftwareSerial remains a compile-time fallback. No MIDI parser, output, printing or tempo calculations in the RX callback. The foreground loop drains receive data first in bounded batches, interleaves nonblocking UART service, detects ring overflow and updates LED only on changes. The existing 512-byte playback FIFO and held-note bitmap remain; no extra hardware, malloc, return channel or debug traffic on MIDI OUT.

## Select a matching profile before uploading

Edit the defines at the top of GMMIDI_NANO.ino and compile for Nano ATmega328P. Disconnect the EMT-10/SC-55 MIDI IN while uploading/resetting. Check IDE flash/SRAM report. The baud is fixed for an uploaded sketch; there is no autobaud. Mismatching host and Nano baud can produce invalid data.

- HOST_BAUD=9600UL (default): GMMIDI modes 2/3 raw, 4/5 legacy buffered, 6/7 framed MIDI Clock.
- HOST_BAUD=19200UL (experimental): GMMIDI modes 8/9 framed MIDI Clock. Recompile/upload 9600 profile before returning to modes 2–7 or earlier players.
- CLOCK_LEAD_US=80000UL (default): nominal 80 ms framed startup lead. 40000UL for minimum-delay experiments; 160000UL for conservative buffering. Legacy 4/5 keep 160 ms.
- USE_NEOSWSERIAL=0: use standard SoftwareSerial instead; the custom 255-byte ring is not used.

## Timing and limits

Clock is generated locally by Nano at 24 pulses per quarter; MIDI Start/Stop generated in clock modes. The transport strips private tags, preserves musical data/running status, and pauses clock phase on underrun. Smaller buffering reduces jitter tolerance, not actual song tempo. More than 127 music bytes in a quantised clock frame causes explicit abort in GMMIDI rather than dropping bytes. Existing 25/30 Hz musical timing resolution remains; clock pulses are interpolated. Baud rate raw limits 960/1920 bytes/s at 8N1, less framing overhead (50/60 bytes/s plus tempo records). MIDI OUT 3125 bytes/s before clock and other messages. No CRC/ACK/flow control; possible undetected serial corruption. Ring overflow and playback overflow fail closed; D13 steady on fault, blink buffered, off idle. Physical RX timing, serial integrity, actual latency, SRAM usage and AVR compilation are not yet verified. The two-second watchdog is retained. Do not use for unrestricted MIDI real-time or MIDI IN.

## Validation

The exact sketch (Git blob 5328885813a433a6fcf853dc27dbb1e465b0c4d1) was compiled with desktop g++ and mock Arduino, NeoSWSerial and SoftwareSerial APIs. 46 host checks across six build profiles passed: raw byte integrity, tempo change/193 clock pulses, legacy 160 ms, incomplete frame withholding and STOP, overflow recovery, backpressure, watchdog and RX ring wrap. At 80 ms, simulated first music 81.042 ms (9600) and 80.521 ms (19200) after the first start byte; at 40 ms/19200, 40.521 ms. These are ideal mock results, not hardware latency benchmarks. Real NeoSWSerial ISR sampling and AVR compilation remain to be tested. See [GMMIDI](../../README.md) for matching executable, [framed protocol](../../../../transport/PROTOCOL.md) for wire format.

Credit: SlashDevin's NeoSWSerial library (external dependency, not redistributed), and the project's existing MIDICLOCK v0.2 / MIDISD v0.3 code.

### Arduino IDE compilation update — 29 November 2026

The owner confirmed that the sketch now compiles after installing NeoSWSerial through Arduino IDE. Actual SRAM/flash figures, upload and physical playback tests have not been reported.
