# Shared MIDI interface — Model III

> **Development freeze:** Universal Pico 2 v0.5 development has moved to [Orchestra MIDI](https://github.com/royedmund/TRS-80-Model-III-Orchestra-Midi/blob/main/FIRMWARE-DEVELOPMENT.md). This repository retains the pre-alpha v0.4 source and existing file-player clients until Orchestra is stable and all compatibility checks pass. The known-working hardware checkpoint remains v0.2.1; v0.4 is experimental. No firmware promotion yet.

[Unified MIDI coprocessor development specification](UNIFIED-MIDI.md): one operational Pico 2 firmware for file playback, games and bidirectional Orchestra. Proposed features are not yet implemented; the protocol below describes the current v0.4 source.

The only supported hardware for project development is the [Pico 2 native USB OTG interface](Pico2/OTG/README.md): Model III RS-232, bidirectional MAX3232 at 3.3 V, Pico UART1 GP4/GP5, USB MIDI 1.0 adapter, sound module. Default 19200 8N1 (9600 build also available). Use a matching firmware baud. Preserve the hardware-tested UF2.

## File playback
MIDIPLAY and MIDITRAK use the existing SMF upload protocol (A5, length, CRC16, 128-byte blocks, 50 play, 3F status, 18 cancel). No changes to their CMD files. MIDITRAK optionally uses 56/57 telemetry.

## Live audio (v0.4 experimental)
For games, native score players and other applications:
- With file playback idle and Pico ready, send one byte 58h to enter live mode. No response is sent. Do not send 58h as an in-session command; it is ordinary MIDI data in this mode.
- Stream channel voice bytes, including running status. Complete universal GM1/GM2 System On messages are supported. Other SysEx and system messages are ignored. No automatic GM reset in live mode.
- Send F4h to close the live session after application note-offs. This private byte is intercepted even mid-message; normal cleanup follows. Allow cleanup/ready LED before opening a file player. FEh is an optional keepalive and not forwarded. Ten seconds without input closes the session and releases notes. Do not run two clients simultaneously.
- Live mode is one-way and does not acknowledge delivery; no cable detection at the TRS-80. Keep message density within the paced USB MIDI output capacity. A USB fault may require reconnect and synth panic.
- After a client crashes, wait at least ten seconds without serial traffic, or reset the Pico before launching another client.

Build `Build-PicoOTG.ps1 -Target Visual -Baud 19200 -Clean` for file playback, visualisation and live MIDI in one UF2. Player target also includes live mode but omits visual telemetry. Test target is standalone only. Experimental source, not yet cross-compiled or hardware tested. v0.2.1 is the known-working file-playback checkpoint, not live compatible.

## Project migration checkpoint — 3 December 2026

| Project | Migration revision | Validation |
|---|---|---|
| [EMT-10 Invaders](https://github.com/royedmund/TRS-80-Model-III-EMT-10-Invaders) | [9fa6c55](https://github.com/royedmund/TRS-80-Model-III-EMT-10-Invaders/commit/9fa6c5569ba47c8575c113e3ce742da6d1dee44b) | New 5877-byte INVADERS.CMD, load records checked |
| [Space Invaders](https://github.com/royedmund/trs80-space-invaders) | [c5bb492](https://github.com/royedmund/trs80-space-invaders/commit/c5bb49230cec065661f69638cd9674af3c34447e) | SC-55/GAIA source migration; rebuild with zmac. Independent encoder differed from historical GAIA payload by two bytes in length, so no replacement MIDI game binaries published. |
| [Orchestra MIDI](https://github.com/royedmund/TRS-80-Model-III-Orchestra-Midi) | [06e4876](https://github.com/royedmund/TRS-80-Model-III-Orchestra-Midi/commit/06e48765c17aa20805927022fbeccdd354205a62) | Source; original matching ORCH90/CMD required locally |
| [GIF Player](https://github.com/royedmund/TRS-80-Model-III-GIF-player) | [84c039d](https://github.com/royedmund/TRS-80-Model-III-GIF-player/commit/84c039d69a6854d1da5011903820a175101f300f) | Source; local upstream GIF archive and zmac required |
| [Parallel-port prototype](https://github.com/royedmund/TRS-80-Model-III-Pico-MIDI) | [85b30c2](https://github.com/royedmund/TRS-80-Model-III-Pico-MIDI/commit/85b30c2a67196cfe68a58cb9dc6c89d08942137c) | Retired, redirect only |

Host C++ test of the exact committed live MIDI decoder and test source (Git blob hashes verified) passed with g++ -std=c++17 -Wall -Wextra -Werror. Tests cover channel voice, running status, GM2 reset packetization and unsupported SysEx filtering. The whole RP2350 firmware, serial session handling and hardware are not covered by that test. No physical migration testing or firmware cross-build yet. MIDIPLAY.CMD and MIDITRAK.CMD unchanged.
