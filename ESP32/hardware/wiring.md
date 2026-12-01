# NodeMCU ESP-32S V1.1 prototype wiring

Use pin names, not generated illustrations. MAX3232 notch left: upper row left-to-right 16 through 9; lower row left-to-right 1 through 8. ESP32 USB left, antenna right: the original left header becomes the upper row; count from USB end. Confirm markings on actual board.

| MAX3232 pin | Connect |
|---|---|
|1|C1 to 3|
|2|C3 to GND|
|3|C1 to 1|
|4|C2 to 5|
|5|C2 to 4|
|6|C4 to GND|
|7|DB25 5 CTS|
|8|DB25 4 RTS|
|9|GPIO35 CTS|
|10|GPIO26 RTS|
|11|GPIO17 TX|
|12|GPIO34 RX|
|13|DB25 2 TXD|
|14|DB25 3 RXD|
|15|Common GND, DB25 7|
|16|3.3 V and C5 to GND|

C1–C5 are 100 nF ceramic. Never bridge pins 7/8 or 11/12. DB25 assumes direct DTE wiring; verify cable continuity. Add optional 10k pull-up from GPIO26 to 3.3V to hold host paused during reset.

## MIDI OUT
- R1 220 ohm: +5 V to DIN pin 4.
- R2 220 ohm: BC547 collector to DIN pin 5.
- R3 4.7k: GPIO25 to BC547 base.
- R4 10k: base to GND.
- Emitter to GND; DIN pin 2 to source ground; pins 1/3 NC.
- C6 100 nF and C7 22 uF electrolytic independently across 5 V and GND (C7 positive to 5 V).
- Verify transistor lead order and DIN numbering on actual parts.

Separate 3.3 V and 5 V positive rails, common grounds. If using external 5 V for MIDI, do not tie it to USB 5 V. Before attaching host/synth verify 3.3 V at pin 16, positive charge pump at pin 2 and negative at pin 6 (typically around +/-5–6 V), and no MIDI loop current while GPIO25 is idle LOW. Verify MIDI 31250 8N1 on scope, then test RTS/CTS and file upload. Prototype not yet hardware validated.
