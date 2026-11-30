# 74HCT244 alternative MIDI output buffer

Use available SN74HCT244N (DIP-20) stock for the prototype. Preferred parts for new builds remain 74HCT125 or 74AHCT125 (smaller DIP-14, fewer unused inputs; AHCT offers additional drive margin). HCT244 is not pin-compatible; rewire according to this guide. TI specifies 4.5–5.5 V supply, 2 V minimum input high and ±6 mA output drive. No firmware changes. Prototype not electrically validated.

![74HCT244 output schematic](74hct244-midi-out.svg)

## Connections

| Pin | Connection |
|---|---|
| 1 | Ground (enable group 1) |
| 2 | MCU MIDI TX; 10k pull-up to MCU logic supply |
| 18 | 220 ohm to DIN pin 5 (direct MIDI OUT) |
| 19, 20 | +5 V (disable group 2, VCC) |
| 10 | Ground |
| 4, 6, 8, 11, 13, 15, 17 | Ground (unused inputs) |
| 3, 5, 7, 9, 12, 14, 16 | No connection |

100 nF ceramic between pins 20 and 10, close to IC. DIN pin 4 to +5 V through 220 ohm; DIN pin 2 source shield/ground; DIN 1/3 NC. Common ground between MCU and buffer. Do not feed 5 V into MCU GPIO.

| Build | TX input | Pin 18 destination |
|---|---|---|
| Pico 2 | GP4 | 220 ohm to DIN5 |
| ESP32 | GPIO26 (provisional) | 220 ohm to DIN5 |
| MidiMuso | GP4 | Existing MIDI OUT selector common, replacing external AHCT125 only; no extra DIN resistors |
| Mega 2560 | D16 TX2 | 220 ohm to DIN5 |
| Nano (optional buffer) | D1 | 220 ohm to DIN5; existing direct circuit remains preferred |

For MidiMuso, keep existing onboard output circuit and do not parallel the original buffer or Pico TX. Verify selector wiring. Use existing pull-ups where fitted, rather than duplicating. Check idle high, output low and MIDI loop current with a suitable test load before connecting SC-55 or EMT-10. Check actual manufacturer datasheet for stock IC. 

[TI SN74HCT244 datasheet, rev I](https://www.ti.com/lit/ds/symlink/sn74hct244.pdf), sections 4 and 5.
