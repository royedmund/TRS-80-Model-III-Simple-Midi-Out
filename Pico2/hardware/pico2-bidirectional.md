# Pico 2 bidirectional RS-232 MIDI OUT prototype

Use a 3.3 V-compatible MAX3232 module exposing both drivers and receivers. This is the current design for PICOFILE v2.1 and PICOMIDI v1.1. See the [updated BOM](pico2-bom.csv) and [matching firmware profiles](../firmware/GMIDI_PICO2/README.md). The original 74AHCT125 MIDI output driver is retained. USB powers the Pico and both voltage rails.

![Breadboard placement and connections](pico2-bidirectional-breadboard.svg)

| TRS-80 DB25 | MAX3232 | Pico 2 |
|---|---|---|
| 2 TXD | R1IN → R1OUT | GP1, physical 2 |
| 3 RXD | T2OUT ← T2IN | GP0, physical 1 |
| 5 CTS | T1OUT ← T1IN | GP3, physical 5 (software RTS) |
| 4 RTS (optional) | R2IN → R2OUT | GP2, physical 4 (reserved, unused by firmware) |
| 7 GND | GND | common GND |

GP3 low at MAX3232 TTL input means ready; add 10k pull-up to 3V3 to hold not-ready during reset. GP2/GP3 are GPIO, not configured as UART hardware flow-control pins. P toggles host CTS polarity; verify E8 bit 7 on real hardware. Do not assume module DB9 pin labels/directions; check continuity. Stop-and-wait return data has no automatic CTS gating.

## Breadboard placement (top view, USB and DIP notch left)

63-column board. Pico headers c15–34 and h15–34, USB left; upper pins 40–21, lower 1–20. DIP-14 across center gap e44–50 and f44–50, notch left; top pins 14–8, bottom pins 1–7. MAX3232 and DIN are off-board jumper connections.

| Net | Access holes and connections |
|---|---|
| +5 V | a15 (VBUS pin 40) to upper +5V rail; a44 (AHCT14), j47 (AHCT4), a48 (AHCT10), a45 (AHCT13) to +5V; a54 to +5V, resistor b54–b58 (220Ω), a58 to DIN4 |
| +3.3 V | a19 (Pico36) to lower +3V3 rail; MAX VCC; j37 and j38 to +3V3, 10k resistors g37–g39 (RTS) and i38–i40 (TX); j39 to j19 (GP3), j40 to j20 (GP4) |
| Ground | a17 (Pico38), j17 (Pico3) to ground rails; j44 (AHCT1), j48 (AHCT5), j50 (AHCT7), a49 (AHCT9), a46 (AHCT12) to ground; MAX GND, DB25 pin7, DIN2 source shield |
| Host data | MAX R1OUT → j16 (GP1) |
| Return data | j15 (GP0) → MAX T2IN |
| CTS | j19 (GP3) → MAX T1IN |
| Optional RTS | MAX R2OUT → j18 (GP2) |
| MIDI TX | j20 (GP4) → j45 (AHCT2) |
| MIDI output | j46 (AHCT3) → j54, resistor g54–g58 (220Ω), j58 → DIN5 |
| Decoupling | capacitor 100 nF b44–b42; a42 to upper ground rail |
| NC | AHCT6,8,11; DIN1,3 |

Join the upper/lower ground rails and bridge split rails as needed. Do not join 5V and 3V3. Resistors use separate terminal strips; no bypass jumpers. Never apply 5 V or RS-232 voltage to Pico GPIO. Verify pin numbering, continuity, supply and idle voltages before connecting a synth. Prototype placement only; hardware not tested.

References: [Pico 2 pinout](https://pip-assets.raspberrypi.com/categories/1005-raspberry-pi-pico-2/documents/RP-008301-DS-1-Pico-2-Pinout.pdf), [TI MAX3232](https://www.ti.com/product/MAX3232), [TI SN74AHCT125](https://www.ti.com/product/SN74AHCT125).

## Available-parts alternative: 74HCT244

[74HCT244 wiring and schematic](../../Shared/hardware/74hct244-midi-out.md). Use existing DIP-20 stock in place of the external 74HCT125/74AHCT125 where required. Preferred parts for new purchases remain the 125 devices. Retain the existing 220 ohm output resistors. No firmware changes; hardware validation pending.

## Complete 74HCT244 prototype circuit

![Raspberry Pi Pico 2 RS232 MIDI schematic](rs232-midi-74hct244.svg)

[Full-size schematic](rs232-midi-74hct244.svg). Use the [shared DIP-20 pin table](../../Shared/hardware/74hct244-midi-out.md). The original 125 design is retained and preferred for new purchases. GP2 / DB25 pin 4 optional and unused by firmware. VBUS pin 40 = 5 V; 3V3 OUT pin 36 = 3.3 V. No firmware changes.
