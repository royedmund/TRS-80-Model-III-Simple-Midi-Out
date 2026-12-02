# GMIDI ESP32 v2.0 — Raw MIDI, no flow control

This is the new experimental ESP32 baseline. RawFlow remains available as the old CTS experiment. Other hardware targets are unchanged.

## Download and run

- Upload GMIDI_ESP32/GMIDI_ESP32.ino using Arduino IDE (NodeMCU-32S, Arduino-ESP32 4.0.0 pin-name fix in firmware v2.0.1; compilation not independently verified). Default HOST_BAUD is 9600. For experimental 19200 change the #define and reflash.
- Import MIDIPLAY.CMD using IMPORT2 MIDIPLAY.CMD MIDIPLAY/CMD. Execute MIDIPLAY.
- Select a FreHD SD .MID file. F=file init, G=GM1, H=GM2; 6=9600/25 Hz, 7=9600/30 Hz, 8=19200/25 Hz, 9=19200/30 Hz. Default 6. Match firmware baud! CLEAR returns to browser, BREAK exits. Natural EOF returns to browser.
- USB monitor 115200 shows cumulative counters every five seconds. TXqueued is bytes accepted by TX driver, not confirmed physical delivery. FIFO_OVF/RING_FULL count reported events, not lost bytes; event queue saturation could undercount. No exact loss counter without end-to-end framing.

## Wiring — preferred MAX3232 module

Prototype photographs show a blue DB9 MAX3232 breakout with four header labels GND, TX, RX, VCC and onboard C1–C5. Power from NodeMCU 3.3 V, common ground. Connect module TTL output (typically TX, verify on scope) to GPIO34; leave TTL input open. DB25 pin 2 must reach the module RS232 receiver input; DB25 pin 7 must reach DB9 pin 5. The photographed gender changer does not establish signal routing. Verify with continuity (unpowered) and scope before connecting. No RTS/CTS wiring.

![Module wiring schematic](module-wiring.svg)

MIDI output: GPIO25 via 4.7k to BC547 base, 10k base to ground, emitter ground, collector via 220 ohms to DIN pin 5. +5V via 220 ohms to DIN pin 4; DIN pin 2 ground, pins 1 and 3 unused. 100nF and 22uF across 5V and ground. Check transistor pinout and DIN numbering.

### Alternative discrete MAX3232 wiring

DB25 2 TXD -> MAX3232 13 R1IN / 12 R1OUT -> GPIO34; DB25 7 -> common GND. GPIO25 -> existing BC547 MIDI OUT (inverted UART). Disconnect RTS/CTS (GPIO26/35), host return TX GPIO17 unnecessary. Keep MAX3232 charge pump wiring. No XON/XOFF.

## Implementation

16 KiB UART1 RX ring, FIFO threshold 16, timeout 2 symbols, dedicated high priority forwarding task, UART2 4 KiB interrupt-driven TX ring, independent event consumer and low priority diagnostics. Read one byte blocking then drain available bytes in chunks up to 256. No MIDI parsing or filtering on ESP32. No Wi-Fi/Bluetooth started. No finite ring guarantees zero loss; test counters under sustained load.

TRS-80 polls EA bit 6 only; bounded TX wait and periodic BREAK/CLEAR check. No E8 modem status polling. Running status preserved; existing FreHD sector buffering, Format 0, Format 1 RAM/SD conversion up to 16 tracks, GM/GM2 initialization, selected SysEx and 16-channel dashboard retained. Inherited PPQN and 16-bit event/merge limits apply. 25/30 Hz timing and 960/1920 B/s wire limits still apply. Experimental 19200 requires matching firmware and verified physical UART capability. No MIDI Clock generation. Build: python3 build.py MIDIPLAY.

CMD assembled and record structure checked; firmware source not compiled, full player not emulator/bench tested. Start at 9600 with a small Format 0 file. Original Nano player and FreHD credits retained in source.
