# GMMIDI v0.1 — General MIDI player for TRS-80 Model III

Dedicated name and display for the verified SC55PLAY v0.2.1 engine. The executable differs only in fixed-length UI text; the MIDI engine, SD reader, memory addresses, timing and cleanup are unchanged.

## Installation

Copy [GMMIDI.CMD](GMMIDI.CMD) in binary mode to LDOS as GMMIDI/CMD (5,588 bytes, load 6000h–7577h). Copy MIDI files using short 8.3 filenames to the FreHD FAT SD card. At LDOS Ready enter GMMIDI. Choose a file; select 2/3 for raw 25/30 Hz or 4/5 for buffered 25/30 Hz with the [shared fast Nano v0.3 firmware](../firmware/serial_to_midi_fast/serial_to_midi_fast.ino) only. CLEAR returns to the directory, BREAK exits to LDOS.

## General MIDI preservation

All 16 original channel assignments, all 128 Program Change values, both bank-select bytes (CC0/32), original percussion pitches on channel 10, notes, velocities, controllers, polyphonic pressure, channel pressure and pitch bend pass through unchanged. No EMT-10 adaptation, automatic reset, channel folding, instrument substitution, voice stealing or transposition. Running-status compression changes wire encoding only. GM System On is transmitted only when present in the file; otherwise the receiving module retains its existing settings. Supported complete Roland GS DT1 writes pass validation and are transmitted; other SysEx, fragmented messages and F7 escapes are skipped. Existing receiver delay and end/abort cleanup are separate from musical events. Timing is quantised to the LDOS clock and limited by serial bandwidth and receiving synth polyphony.

Native format 0, synchronous PPQN, 32-bit track length, max individual delta or event length 65535. Format 1 requires merging, without EMT-10 adaptation: `python ../convert_midi.py INPUT.MID OUTPUT.MID` (the legacy converter checks a 65535-byte track limit). See [SC55PLAY documentation](../sc55play/README.md) for full engine and SysEx limitations. Try the original [IGNITN16.MID](../sc55play/IGNITN16.MID) all-instrument demo.

## Validation

Eight GM semantic-stream checks passed on the renamed CMD (all 128 programs on every channel, with/without GM System On, all four modes). Six existing full-song tests and five CLEAR/BREAK tests passed. Physical hardware and cycle-accurate timing remain unverified. Rebuild using `python build.py`; run `node test_gmmidi.js` (Node.js 18+) for regression checks. Existing SC55PLAY and EMT-10 executables and firmware remain unchanged.
