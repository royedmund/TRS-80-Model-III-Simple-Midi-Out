# MIDIPLAY v1.0 — Model III GM1 file player

Supported client for [PICOOTG](../Pico2/OTG/README.md), on Model III with 48 KB, LDOS 5.3.1 and FreHD. Original files are read without conversion or SD writes. Pico handles validation, merging and timing.

## Build and install

Run `python build.py` in this directory. Outputs MIDIPLAY.CMD (3,270 bytes) and MIDIPLAY.MAP. Load 6000h–6C5Dh; entry 6000h. Import the binary via FreHD IMPORT2. If LDOS reports a load-format error, verify the source file size, delete the old LDOS copy and reimport. The executable uses explicit 128-byte load records; successful loading and playback reported on 3 December 2026.

## Controls

- 1–9 select file/folder; N next page; R restart; U parent.
- D 9600; F 19200; Enter remembered baud (initially 19200). Match firmware.
- CLEAR during playback returns to list; BREAK exits. CLEAR during upload exits; allow four seconds for the firmware watchdog before retrying.

Requires both serial directions and PICOOTG player firmware. PICOOTGTEST is standalone only. Wait for ready LED.

## GM1

SMF Format 0/1 PPQN, 64 tracks, 256 KiB. CRC16-CCITT-FALSE, 128-byte blocks, explicit CRC NAK retries; lost ACK aborts. PICOOTG automatically sends GM1 reset. All 16 channels, programs 0–127, percussion channel 10, velocity, pitch bend, pressure, controllers and RPN messages preserved. Sound generation is external. Selected complete universal SysEx supported; other SysEx skipped. No formal compliance claim.

## References and status

MIDI Association RP-003 General MIDI System Level 1; William Barden Jr., TRS-80 Assembly Language Subroutines (1982); Hubert S. Howe Jr., TRS-80 Assembly Language (1981). [General MIDI](https://midi.org/general-midi) · [TRS-80 Assembly Tips](https://www.trs-80.com/sub-tips-assembly.htm).

[Working hardware baseline](../Pico2/OTG/WORKING-BASELINE.md). Full-song verification and timing optimisation pending.
