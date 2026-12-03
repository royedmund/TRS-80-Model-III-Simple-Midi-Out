# MIDITRAK v0.3 — graphical MIDI player

Replaces the earlier experimental pattern editor (available in Git history). No editing, conversion, tempo override or song truncation. Uses the same read-only FreHD browser, original SMF upload and playback protocol as MIDIPLAY. Model III, 48 KB, LDOS 5.3.1. Format 0/1 PPQN, 64 tracks, 256 KiB, subject to existing firmware's supported MIDI messages.

## Screen
16 vertical nine-step block-graphics meters, channel numbers, peak/current MIDI note names, file path and playback state. Actual successfully dispatched Note On velocity/held notes, including brief notes between polls. This is not audio amplitude, sustain-aware voice tracking or a spectrum analyzer. No instruments are changed. Direct video RAM writes; no graphics hardware required. Updates at approximately five LDOS ticks plus communication/render time.

## Install
Copy MIDITRAK.CMD (4007 bytes) to SD, IMPORT2 MIDITRAK.CMD MIDITRAK/CMD, then MIDITRAK. Select file, Enter plays at last selected baud; D=9600, F=19200. CLEAR returns to file browser during playback, BREAK exits. Wait for Pico ready before next song.

Existing PICOOTG works in compatibility mode (static screen, no false bars). For live meters build optional PICOOTGV:

```powershell
cd Pico2\OTG\firmware
.\Build-PicoOTG.ps1 -Target Visual -Baud 19200 -Clean
```

Flash build-19200/PICOOTGV.uf2 after backing up the working UF2. This optional build uses the current v0.2.2 player source, not the hardware-verified v0.2.1 binary. Existing MIDIPLAY and PICOOTG targets retain their protocol and behavior; Both still builds original Test and Player. Hardware verification pending.

For complete Windows build, flashing and diagnostic steps, see the [PICOOTGV firmware guide](../Pico2/OTG/README.md#picootgv-visualiser--windows-11).

## Telemetry protocol
Idle command 56h -> 56h capability byte; older firmware silently ignores it, host times out once and uses ordinary 3Fh polling. During playback (or after it finishes in idle), command 57h -> status byte plus 32 bytes, sixteen pairs velocity 0..127 / note 0..127 or FFh if none. Snapshot clears transient peaks; held notes remain. Host consumes complete frame before drawing or checking stop keys. Existing 3Fh, A5h, upload, play and cancel unchanged. No unsolicited bytes. 33 bytes per snapshot: about 17 ms at 19200 baud, 34 ms at 9600. UART FIFO and rendering timing require hardware confirmation.

Build CMD using Python 3: python build.py. 128-byte LDOS records, 6000h–6F26h. CMD record round-trip verified. Compiled Z80 screen and meter routines exercised in an instruction-subset emulator with mocked ROM clear: all 128 velocities, 16 channel positions, note names, file path and screen labels verified. UART, ROM and hardware timing not emulated. No firmware cross-build or physical verification yet.

The current common Visual firmware additionally supports [live MIDI applications](../INTERFACE.md); MIDITRAK uses file playback as before.
