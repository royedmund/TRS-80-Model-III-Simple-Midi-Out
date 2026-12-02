# MIDI library policy

Nano: NeoSWSerial and optional FortySevenEffects MIDI Library 5.0.2. Preserve existing CTS transport.
Pico 2 USB: Pico SDK 2.3.0 with separate TinyUSB 0.20.0 providing native MIDI host support; standalone scale playback verified on LEKATO. Raw serial bridge pending verification.
MidiMuso: deferred; existing legacy firmware retained.

[Arduino MIDI Library](https://github.com/FortySevenEffects/arduino_midi_library) · [TinyUSB](https://github.com/hathach/tinyusb) · [MIDI Association](https://midi.org/).

Validate matching baud, buffering, timing, cancellation and dense playback before promoting experimental firmware.
