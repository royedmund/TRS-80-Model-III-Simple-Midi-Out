# Mega 2560 wiring and breadboard placement

Direct 5 V UART MIDI OUT is the minimal prototype. A buffer is optional for protection; HCT125/AHCT125 preferred for new purchases, HCT244 available-stock alternative. The existing v0.2 firmware uses NANOMIDI.CMD and one-way RX plus CTS. **v0.3 CRC/ACK/retry and MEGAMIDI.CMD are planned, not implemented.** D18 return connection is required only for the future bidirectional firmware.

![Wiring schematic](rs232-midi-direct.svg)

![Breadboard layout](rs232-midi-breadboard.svg)

## Connections

| TRS-80 DB25 | MAX3232 module | Mega |
|---|---|---|
| 2 TXD | R1IN → R1OUT | D19 RX1 |
| 3 RXD | T2OUT ← T2IN | D18 TX1 (planned v0.3 only) |
| 5 CTS | T1OUT ← T1IN | D22 RTS |
| 7 GND | GND | GND |
| — | VCC | +5 V compatible module |

For v0.2 disconnect D18 from T2IN and tie T2IN low if module does not already terminate it. DB25 pin 4 unused. Use a MAX3232 module exposing both drivers; check real module labels and DB25 adapter continuity. Never connect RS232 voltage to Mega GPIO. D22 has 10k pull-up to +5 V; high pauses, low ready.

## Resistor connection schedule

| Ref | Value | Lead 1 | Lead 2 |
|---|---|---|---|
| R1 | 220 Ω | +5 V rail, column 25 | a25 (DIN4 via b25) |
| R2 | 220 Ω | e17 (D16 via d17) | e21 (DIN5 via d21) |
| R3 | 10 kΩ | +5 V rail, column 13 | a13 (D22 via c13) |
| R4 | 10 kΩ optional for direct output | +5 V rail, column 17 | a17 (D16 via d17) |

Resistors are non-polarised. Each body bridges two different nets; never insert both leads into the same connected terminal strip. For buffered output R2 goes from buffer pin 18 to DIN5 instead; R4 pulls up buffer input. The separate schematic uses named power nets and explicit junction dots.

## Breadboard hole table

Standard 30-column board, upper a–e terminal groups each column internally connected. Use only the top +5 V/GND rails; verify no split rails. Mega, transceiver and DIN socket are off-board, connected by jumpers.

| Net | Connections |
|---|---|
| +5 V | Mega 5V to top + rail; MAX VCC to same rail |
| Ground | Mega GND, MAX GND, DB25 pin 7, DIN pin 2 to common ground |
| RX | Mega D19 → a5; MAX R1OUT → e5 |
| Return | Mega D18 → b9; MAX T2IN → e9 (future only) |
| RTS | Mega D22 → c13; MAX T1IN → e13; 10k from a13 to + rail |
| MIDI TX | Mega D16 → d17; optional 10k from a17 to + rail |
| MIDI data | 220 ohm resistor e17–e21; DIN5 → d21 |
| MIDI supply | 220 ohm resistor + rail–a25; DIN4 → b25 |
| Shield | DIN2 → ground rail |
| NC | DIN1/3, DB25 pin4; DB25 pin3 for v0.2 |

USB supplies the Mega and interface. MAX3232 breakout has onboard capacitors; if using a bare IC follow its manufacturer charge-pump and decoupling requirements. Optional buffered design requires 100 nF at its power pins and separate wiring: [74HCT244 pin table](../../Shared/hardware/74hct244-midi-out.md), [existing v0.2 buffered schematic](rs232-midi-74hct244.svg). Do not fit both direct and buffered MIDI output paths simultaneously.

Check continuity, RTS reset state, UART idle high, 31250 baud and MIDI loop current using a test receiver before attaching synth. Prototype not electrically tested.
