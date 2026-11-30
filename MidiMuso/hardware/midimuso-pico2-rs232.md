# MidiMuso picoMIDI V1.1 + Pico 2 — RS-232 interface

Alternative hardware for PICOFILE v2.1; experimental, not electrically tested. Based on the manufacturer's June 2023 V1.1 board photographs, supplied July 28 2023 schematic and UART jumper table. The existing native firmware and TRS-80 CMD are unchanged. Initial mode: two mirrored MIDI OUT ports. MIDI IN, MIDI THRU from external input, DIP configuration and independent output routing are not part of this playback test.

![Connection diagram](midimuso-pico2-rs232.svg)

## Board supplier

[Purchase the MidiMuso picoMIDI board on Tindie](https://www.tindie.com/products/Robertron2084/pico-midi/). Check the listing for current stock and kit contents.

## 1. Board configuration

Fit a Raspberry Pi Pico 2 (not original RP2040 Pico) in the correct orientation, USB toward the selector banks. The complete interface is powered exclusively by +5 V from the Pico 2 USB connector. USB VBUS (J7 / physical pin 40) powers the onboard 4050 and external 74AHCT125. The Pico's regulated 3V3 OUT (J7 / physical pin 36) powers the MAX3232 and pull-ups. Use a common signal ground, leave J16 USB power override open, and do not connect external 12 V or Eurorack power. Do not join VBUS and 3V3 or inject power into VBUS from a second supply. Follow manufacturer's assembly instructions. J5 is the exposed GPIO0–15 header; J7 exposes the remaining pins and supply rails. Verify the silkscreen and continuity before connecting.

| Selector | Factory default | First prototype |
|---|---|---|
| MIDI IN RX | GP1 / UART0 | Remove all shunts; leave disconnected |
| MIDI OUT 1 TX | GP0 / UART0 | Remove all shunts; external 5V logic drives selector common |
| MIDI OUT 2 TX | GP4 / UART1 | Remove all shunts; same external 5V logic drives selector common |

The logical output source is GP4 for both. **Do not fit GP4 shunts when using the external level shifter.** The selector's signal/common side (marked by the circular symbol in the board legend) is not a Pico GPIO pin. Identify by unpowered continuity to CD4050 inputs (OUT1 U1C/U1D, OUT2 U1E/U1F) and verify that it is isolated from the GPIO row with shunts removed. Never apply 5V to a selector GPIO-side pin. Do not connect multiple GPIOs together through selector shunts.

The board's available selectors are TX GP0/4/8/12/16, RX GP1/5/9/13/17. These route physical pins; they do not set baud or configure UARTs in firmware. GP4 and GP8 are alternate pins for the same UART1 TX, not two independent UARTs.

## 2. RS-232 connection

Power the MAX3232 breakout from the Pico's regulated 3V3 OUT, not VBUS. Use a breakout with both transmitters and both receivers exposed; check the actual module pinout. DB25 pin numbers are connector pin numbers, not wire colours.

| TRS-80 DB25 | MAX3232 signal path | Pico 2 header |
|---|---|---|
| 2 TXD | R1IN → R1OUT | J5 GP1 / physical pin 2 |
| 3 RXD | T2OUT ← T2IN | J5 GP0 / physical pin 1 |
| 5 CTS | T1OUT ← T1IN | J5 GP3 / physical pin 5 |
| 4 RTS (optional, not used by firmware) | R2IN → R2OUT | J5 GP2 / physical pin 4 |
| 7 signal GND | GND | J5 GND / physical pin 3 or 8 |
| — | VCC | J7 3V3 OUT / physical pin 36 |

10k resistor from GP3 to 3V3 keeps the host paused at reset. GP3 low means ready at the MAX3232 TTL input; the MAX3232 inverts this into positive asserted CTS. PICOFILE checks E8 bit 7; P toggles the status polarity if necessary. GP2 is reserved, not required. This is receiver-driven CTS flow control plus stop-and-wait ACK replies, not automatic bidirectional UART hardware handshaking. Do not assume a DB9 adapter uses straight-through wiring; verify with meter. Never connect RS-232 voltages directly to Pico GPIO.

## 3. MIDI output voltage compatibility

The supplied schematic shows a 4050 powered from VBUS. The TI CD4050B specifies VIH(min)=3.5V with VCC=5V, so 3.3V GPIO is not guaranteed to drive it high. Check the fitted part's exact datasheet. For a conservative prototype use a 74AHCT125 (not HC125) at USB 5V ahead of the selector commons. Do not replace the 4050 with a pin-incompatible chip.

| 74AHCT125 DIP-14 pin | Connection |
|---|---|
| 14 VCC | J7 VBUS / Pico pin 40 (USB 5V) |
| 7 GND | Common ground |
| 1 /1OE | GND |
| 2 1A | J5 GP4 / Pico physical pin 6; 10k pull-up to 3V3 |
| 3 1Y | Both MIDI OUT selector commons, all shunts removed |
| 4,10,13 unused /OE | 5V |
| 5,9,12 unused inputs | GND |
| 6,8,11 unused outputs | NC |

Place 100nF directly across AHCT VCC/GND. The board already contains MIDI output buffers, current-loop resistors, DIN sockets and activity LEDs; do not add the original breadboard's two series 220-ohm resistors in the new logic path. Both 4050 input pairs are driven by the single level-shifted signal; their separate output stages drive the two DIN sockets. Measure logic levels and verify MIDI current-loop operation with the actual fitted 4050; this is a design proposal, not electrical compliance certification.

The schematic appears to show R5=1k from VBUS and R6=2k to ground on the 4N35 collector node (nominal 3.33V with 5V supply, before loading). This is not a bare 5V pull-up; the low-resolution schematic does not establish worst-case safe GPIO voltage or timing. Leave the RX selector disconnected for now. MIDI THRU is a hardware path from MIDI IN, not a third copy of the playback output. Do not assume optocoupler/THRU timing or output buffer thresholds are validated.

## 4. Firmware and first test

Use the existing [PICOFILE.CMD v2.1](../../Pico2/PICOFILE.CMD) and picomidi_native_9600.uf2 from the [successful firmware build](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46269837541/artifacts/15313383916). No new firmware targets required.

1. With USB disconnected, remove selector shunts and verify connections and absence of shorts (especially 5V to 3V3). Check actual breakout direction and ground.
2. Flash the native 9600 UF2 via BOOTSEL, then power via USB only; verify 3V3 and VBUS and that GP3 holds host paused during reset. Measure AHCT output idle high; check each common is isolated from Pico GPIO.
3. Connect DB25 serial, not MIDI instruments yet. Run PICOFILE and upload the GM1 demo at 9600. Confirm ACKs, no CRC errors, and EOF/return. If CTS timeout, verify wiring and polarity; P toggles host polarity.
4. Scope each DIN output using a suitable MIDI test load/receiver; verify 31250 baud, idle and current loop. Connect one synth and play the GM1 demo, then the second output. Verify stop, CLEAR, BREAK, EOF, cable-loss watchdog.
5. Try 19200 only after stable 9600 operation, flashing corresponding native UF2. No autobaud.
6. Keep DIP header unconnected for now. Later wire individual switches to unused GPIO inputs with internal pull-ups; confirm switched-to-ground behaviour through 1k. MIDI IN and independent second PIO TX are future features, requiring firmware and electrical validation.

## References

- [MidiMuso picoMIDI manual](https://midimuso.co.uk/wp-content/uploads/2023/07/picoMIDI_manual-2.pdf), schematic by Rob Cottam / MidiMuso. Source images and board design remain their property.
- [TI CD4050B datasheet](https://www.ti.com/lit/ds/symlink/cd4050b.pdf)
- [TI SN74AHCT125 datasheet](https://www.ti.com/lit/ds/symlink/sn74ahct125.pdf)
- [TI MAX3232](https://www.ti.com/product/MAX3232)
- [Pico 2 documentation](https://www.raspberrypi.com/documentation/microcontrollers/pico-series.html)
- [Existing breadboard implementation](../../Pico2/hardware/pico2-bidirectional.md) and [native firmware guide](../../Pico2/firmware/GMIDI_PICO2/README.md)

Manufacturer PDF could not be fetched in this review; the supplied schematic screenshot and jumper table were used. Confirm against a full-resolution schematic and the actual PCB before assembly.

## Available-parts alternative: 74HCT244

[74HCT244 wiring and schematic](../../Shared/hardware/74hct244-midi-out.md). Use existing DIP-20 stock in place of the external 74HCT125/74AHCT125 where required. Preferred parts for new purchases remain the 125 devices. Connect pin 18 to the existing selector common, not an additional DIN circuit. No firmware changes; hardware validation pending.

## Complete 74HCT244 prototype circuit

![MidiMuso + Pico 2 RS232 MIDI schematic](rs232-midi-74hct244.svg)

[Full-size schematic](rs232-midi-74hct244.svg). Use the [shared DIP-20 pin table](../../Shared/hardware/74hct244-midi-out.md). The original 125 design is retained and preferred for new purchases. J16 open; USB VBUS only. Remove RX and both TX selector shunts; never drive the GPIO-side row with 5 V. No firmware changes.
