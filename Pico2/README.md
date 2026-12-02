# Raspberry Pi Pico 2 — USB MIDI host

Active development: native RP2350 USB host with LEKATO USB-to-MIDI adapter. The standalone scale firmware was compiled and played successfully on physical hardware on 2 December 2026. The serial bridge is the next test; no verified serial playback yet.

## Wiring
| MAX3232 TTL signal | Pico 2 |
|---|---|
| VCC | 3V3 OUT pin 36 |
| GND | pin 8 |
| TX output | GP5 UART1 RX, pin 7 |
| RX input | GP4 UART1 TX, pin 6 |

Verify module signal directions. TRS-80 DB25 pin 2 TX must reach the RS232 receiver, pin 3 RX the transmitter, pin 7 ground. Native micro USB OTG to LEKATO; LEKATO MIDI OUT to synth MIDI IN. External regulated 5 V to VBUS pin 40, ground pin 38. Disconnect PC USB before applying external VBUS.

9600 baud 8N1, raw MIDI, no flow control. UART0 GP0 diagnostic TX at 115200, 3.3 V. No discrete MIDI output circuit for this design.

## Deferred legacy
The existing [native player](PICOFILE.md), [burst player](PICOMIDI.md), [legacy firmware](firmware/GMIDI_PICO2/README.md) and associated build workflow are preserved for the [MidiMuso](../MidiMuso/) board under construction. They are not the USB bridge firmware.

## Native USB file upload
[PICOUSB v0.4 source and build instructions](USB/README.md).
