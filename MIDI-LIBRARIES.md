# MIDI library evaluation and adoption policy

## Active scope
RS232 to DIN-5 only. FortySevenEffects MIDI Library 5.0.2 (MIT) handles generated cleanup on ESP32 and optional Nano build. Timed raw MIDI is preserved; running status encoding disabled in mixed output. Pico unchanged. No wireless or USB MIDI dependencies.

## References
- [FortySevenEffects MIDI](https://github.com/FortySevenEffects/arduino_midi_library)
- [nanomidi](https://github.com/adamheinrich/nanomidi) GPLv3+ reference only; no copied code.
- [MIDI Association DIY projects](https://midi.org/community/midi-software/free-diy-midi-project-software-for-the-raspberry-pi-pico-and-the-pico-w-on-github)

Validate both baud rates, memory, timing, CTS, CRC, cancellation, SysEx and dense playback before promoting library profiles. No verified hardware results yet.
