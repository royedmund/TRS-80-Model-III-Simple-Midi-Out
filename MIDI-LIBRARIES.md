# MIDI library evaluation and adoption policy

## Active scope — RS-232 to DIN-5 MIDI OUT only

All Nano, Pico 2/MidiMuso and independent ESP32 releases target RS-232 input and standard 31250-baud DIN-5 MIDI output. USB MIDI, Bluetooth, Wi-Fi, RTP-MIDI, Ethernet MIDI and other network transports are explicitly out of scope. USB power/programming is permitted. Do not add wireless or USB MIDI dependencies, initialization, menus or build targets. References to alternative transports below are archival research only, not planned features. Evaluate libraries solely for MIDI encoding, running status, SysEx, timing and resource efficiency on the wired path. Preserve existing Pico firmware and independent ESP32 development.

Keep the existing Nano, Pico 2/MidiMuso and ESP32 implementations independently buildable. Do not change stable Pico sources for ESP32 development. Prefer mature libraries where measurable benefits justify dependencies; preserve RS232 framing, CTS, FreHD and host control.

| Reference | Target | Decision |
|---|---|---|
| [FortySevenEffects Arduino MIDI Library](https://github.com/FortySevenEffects/arduino_midi_library) | Nano/ESP32 | MIT; evaluate structured MIDI messages and running status. Raw forwarding may be faster and smaller. Explicitly configure running status; measure flash, SRAM, jitter and byte correctness. |
| [ESP32_Host_MIDI](https://github.com/sauloverissimo/ESP32_Host_MIDI) | ESP32 | Optional transport layer for DIN, BLE, RTP and USB host on suitable chips. Keep native SMF scheduling and UART link independent. Verify dependency licenses and target support before integration. |
| [MIDIUSB_ESP32](https://github.com/aselectroworks/MIDIUSB_ESP32) | ESP32 with native USB | Optional USB device transport; verify TinyUSB/core compatibility and license. Not a USB host implementation. |
| [rppicomidi collection](https://rppicomidi.github.io/) | Pico 2 future branch | Evaluate USB host/device drivers and filters on RP2350; do not assume RP2040 compatibility. |
| [PUMP](https://github.com/rppicomidi/pico-usb-midi-processor) | Pico/ESP32 reference | Filtering, remapping, USB routing; dependencies and hardware protection need review. |
| [nanomidi](https://github.com/adamheinrich/nanomidi) | Reference only | GPLv3+; no source incorporation into MIT firmware without a deliberate licensing decision. |
| [nanoMIDIPlayerPlus](https://github.com/devrainz/nanoMIDIPlayerPlus) | Reference only | Desktop Python application, not ATmega328P firmware. |
| [MIDI Association forum](https://midi.org/community/midi-software/free-diy-midi-project-software-for-the-raspberry-pi-pico-and-the-pico-w-on-github) | Reference index | Links to rppicomidi projects. |

## Acceptance gates
1. Pin exact dependency revisions and retain required copyright/license notices.
2. Build both 9600/19200 profiles; record flash and static SRAM, measure stack headroom, especially Nano.
3. Compare MIDI byte streams (including running status, realtime interleaving, SysEx and cleanup), compare event timing against baseline.
4. Test CTS pauses, CRC errors (native file protocol), CLEAR/BREAK, disconnects, dense 16-channel passages and both SMF formats.
5. Measure real hardware jitter and UART overflow. Never claim physical validation from desktop tests alone.
6. Adopt only if no regressions and measurable benefit or clear maintainability improvement. Keep optional USB/radio transports out of baseline DIN builds.

Status on development branch: FortySevenEffects 5.0.2 integrated for generated cleanup CC on independent ESP32 and optional Nano build; timed raw output unchanged. CI compares Nano build memory and builds ESP32 profiles. No timing or physical validation yet. Pico files unchanged. All non-DIN transports excluded.
