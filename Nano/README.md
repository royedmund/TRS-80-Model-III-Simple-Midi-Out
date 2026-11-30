# Arduino Nano

[Installation](NANOMIDI.md) · [Firmware](firmware/GMIDI_NANO/) · [Wiring](hardware/nano-rs232-cts.svg)

Run `python3 build_nano.py`, `python3 build.py NANOMIDI`, `node test_nano.js` here. Shared reference source and tests are in `../Shared`.

## Available-parts alternative: 74HCT244

[74HCT244 wiring and schematic](../Shared/hardware/74hct244-midi-out.md). Use existing DIP-20 stock in place of the external 74HCT125/74AHCT125 where required. Preferred parts for new purchases remain the 125 devices. Optional only; existing direct output remains unchanged. No firmware changes; hardware validation pending.

## Complete 74HCT244 prototype circuit

![Arduino Nano RS232 MIDI schematic](hardware/rs232-midi-74hct244.svg)

[Full-size schematic](hardware/rs232-midi-74hct244.svg). Use the [shared DIP-20 pin table](../Shared/hardware/74hct244-midi-out.md). The original 125 design is retained and preferred for new purchases. DB25 pin 3/4 unused. Optional buffer only; original direct MIDI circuit remains available. Tie unused T2IN low. No firmware changes.
