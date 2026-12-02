# TRS-80 Model III — RS-232 General MIDI

Play Standard MIDI Files from FreHD on a Model III with 48 KB RAM and LDOS 5.3.1.

## Active interfaces

| Interface | Purpose | Status |
|---|---|---|
| [Arduino Nano](Nano/) | Simple RS-232 to DIN MIDI OUT | Active; retain existing Nano CTS transport |
| [Raspberry Pi Pico 2](Pico2/) | RS-232 to native USB MIDI host, using LEKATO USB MIDI adapter | Active; standalone scale playback verified, serial bridge pending hardware test |
| [MidiMuso](MidiMuso/) | Dedicated Pico 2 MIDI board | Deferred while hardware is being built |

Mega 2560 and ESP32 are retired; their source remains in Git history. No history rewrite.

## Nano
[NANOMIDI.CMD](Nano/NANOMIDI.CMD) · [Player guide](Nano/NANOMIDI.md) · [Firmware](Nano/firmware/GMIDI_NANO/) · [CTS schematic](Nano/hardware/nano-rs232-cts.svg).
Match baud and CTS polarity. Start at 9600 baud. [Nano build workflow](.github/workflows/nano.yml).

## Pico 2 USB
The new design uses a four-pin MAX3232 at 3.3 V, UART1 GP4 TX / GP5 RX, native USB OTG and the LEKATO interface. External regulated 5 V to VBUS pin 40; ground pin 38. Disconnect PC USB before externally powering VBUS. No external transistor or DIN output buffer, no RTS/CTS. Start at 9600 8N1 raw MIDI; the older framed/native-upload players are not compatible with this raw bridge.

See [Pico 2 development status](Pico2/README.md). The standalone USB MIDI scale test was physically verified on 2 December 2026. Serial integration is not yet verified. Legacy Pico native-upload/burst firmware is retained temporarily for the deferred MidiMuso board, not the active USB design.

## Shared resources
[Shared](Shared/) — reference source, tests and GM demos.
[GM1 format 0](Shared/demos/GM1FMT0.MID) · [GM1 format 1](Shared/demos/GM1FMT1.MID) · [GM2 format 0](Shared/demos/GM2FMT0.MID) · [GM2 format 1](Shared/demos/GM2FMT1.MID). Use GM1 for Roland SC-55.

Never connect RS-232 voltage directly to MCU GPIO.

## Credits
MIT project. FreHD by Frédéric Vecoven ([source](https://github.com/fvecoven/FreHDv1)); George Phillips for FreHD reader references; Timothy Mann for EXPORT2; SlashDevin for NeoSWSerial; François Best and contributors for [Arduino MIDI Library](https://github.com/FortySevenEffects/arduino_midi_library); [TinyUSB](https://github.com/hathach/tinyusb). [Library policy](MIDI-LIBRARIES.md) · [MIDI specifications](https://midi.org/).
