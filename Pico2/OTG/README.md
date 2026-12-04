# PICOOTG — native RP2350 USB MIDI host

> **Development freeze:** Universal Pico 2 v0.5 development has moved to [Orchestra MIDI](https://github.com/royedmund/TRS-80-Model-III-Orchestra-Midi/blob/main/FIRMWARE-DEVELOPMENT.md). This repository retains the pre-alpha v0.4 source and existing file-player clients until Orchestra is stable and all compatibility checks pass. The known-working hardware checkpoint remains v0.2.1; v0.4 is experimental. No firmware promotion yet.

PICOOTGTEST and PICOOTG share the register-based USB host driver derived from Dave Robins' MIT-licensed [usbmsc](https://github.com/evaderkrub/usbmsc/tree/13ad9c4671186c3cc94f2ac5fa1ae935324d3607). See [license](firmware/LICENSE-usbmsc).

| Target | Status |
|---|---|
| PICOOTGTEST v0.2 | 32 successful USB transfers, zero errors |
| PICOOTG v0.2.1 | Audible hardware playback reported |
| PICOOTG v0.2.2 | Current diagnostic source; hardware test pending |
| PICOOTGV v0.4 | Optional 16-channel visualisation; build and hardware validation pending |

[Working baseline](WORKING-BASELINE.md). Keep the working v0.2.1 UF2 backed up.

## Windows 11 build

Official Pico SDK 2.3.0 tools and profile required.

```powershell
cd D:\Downloads\TRS-80-Model-III-Simple-Midi-Out
git pull --ff-only origin main
cd .\Pico2\OTG\firmware
.\Build-PicoOTG.ps1 -Target Both -Baud 19200 -Clean
```

Outputs build-19200/PICOOTGTEST.uf2 and PICOOTG.uf2. Use -Target Test or Player individually. -Baud 9600 selects alternative player speed. No additional USB library checkout required.

## Wiring

| Pico 2 | Pin | Connection |
|---|---:|---|
| GP0 | 1 | FT232 RXD, 3.3 V logic |
| GND | 3 | FT232 ground |
| GP4 | 6 | MAX3232 TTL RX |
| GP5 | 7 | MAX3232 TTL TX |
| GND | 8 | MAX3232 ground |
| 3V3 OUT | 36 | MAX3232 VCC |
| GND | 38 | External supply ground |
| VBUS | 40 | Regulated external 5 V |
| Micro USB | | OTG adapter and USB MIDI interface |

FT232 TXD and power disconnected. Never connect RS-232 voltage directly to GPIO. Disconnect external VBUS and OTG before PC BOOTSEL flashing; disconnect PC before restoring external power.

## Standalone test

Flash PICOOTGTEST first; no TRS-80 needed. Capture UART0 at 115200 8N1:

```powershell
python -m pip install pyserial
python -m serial.tools.list_ports -v
python -m serial.tools.miniterm COM12 115200 --raw
```

Replace COM12 if needed. Observe descriptors, endpoints and C-major scale. Repeat by unplug/replug; verify audible output.

## Player

Flash PICOOTG.uf2. UART1 GP4/GP5 via MAX3232, 8N1, no CTS. Solid LED after enumeration and settling. Import [MIDIPLAY.CMD](../../MIDIPLAY/MIDIPLAY.CMD) via FreHD IMPORT2. Match baud. GM1 Format 0/1 PPQN, up to 256 KiB and 64 tracks. CRC16 128-byte upload blocks. Automatic GM1 reset and 100 ms delay. One 4-byte event per USB transfer, minimum 1 ms gap. Selected complete universal SysEx supported; others skipped and counted. No certification claim.

Normal end releases pedals and sends All Notes Off. Cancel uses emergency cleanup if USB remains usable. Uncertain USB failure aborts and requires reconnect; synthesizer panic may be necessary. Three-second host watchdog. CLEAR returns to list during playback; BREAK exits. Wait for ready LED before next file.

## Diagnostics

A5 -> 06 confirms handshake; A5 -> 15 means not ready. State 10 playing, 11 complete/idle, 12 cancelled, 15 fault, 17 timeout. Monitor ready, uartRx, uartFault, packets, errors, late and skipped. v0.2.2 adds port speed and raw SIE status. USB MIDI IN is descriptor discovery only; no hubs, alternate settings or MIDI 2.0. Startup intermittency and late events remain under investigation.

Descriptor test: `cc -std=c11 -Wall -Wextra midi_desc.c test_midi_desc.c -o test_midi_desc` then run.

## PICOOTGV visualiser — Windows 11

Build the optional firmware for [MIDITRAK](../../MIDITRAK/README.md) using the existing Pico SDK 2.3.0 environment:

```powershell
. "$env:USERPROFILE\.pico-sdk\picorc.ps1"
cd D:\Downloads\TRS-80-Model-III-Simple-Midi-Out
git pull --ff-only origin main
cd .\Pico2\OTG\firmware
.\Build-PicoOTG.ps1 -Target Visual -Baud 19200 -Clean
explorer .\build-19200
```

Output: `build-19200\PICOOTGV.uf2`. The script reports the file and SHA-256 hash. Keep a separate backup of the known-working UF2 before building with -Clean or flashing. The optional Visual target uses the current v0.2.2 player source, not the verified v0.2.1 binary.

Disconnect external VBUS power and the OTG adapter. Hold BOOTSEL while connecting the Pico 2 to the PC, release it, and copy PICOOTGV.uf2 to the BOOTSEL drive. Disconnect the PC USB cable before restoring OTG and external power.

Monitor UART0 through the existing 3.3 V FT232 connection:

```powershell
python -m serial.tools.miniterm COM12 115200 --raw
```

Replace COM12 if necessary. Expected banner: `PICOOTGV v0.4 visual telemetry/live MIDI baud=19200`. Wait for USB enumeration and a solid ready LED.

Copy [MIDITRAK.CMD](../../MIDITRAK/MIDITRAK.CMD) to FreHD SD and run:

```text
IMPORT2 MIDITRAK.CMD MIDITRAK/CMD
MIDITRAK
```

Select a file and press Enter at 19200 baud. CLEAR returns to the list; BREAK exits.

| Build target | UF2 output |
|---|---|
| Test | PICOOTGTEST.uf2 |
| Player | PICOOTG.uf2 |
| Visual | PICOOTGV.uf2 |
| Both | PICOOTGTEST.uf2 and PICOOTG.uf2 |

The original MIDIPLAY executable is unchanged. The Visual build adds optional polled telemetry without changing the standard upload commands. Ordinary PICOOTG and Test builds do not enable this feature. MIDITRAK can use standard PICOOTG with a static playback display. Firmware cross-compilation and physical visualiser testing have not yet been confirmed.

## Live audio
Both Player and Visual builds now include experimental live-event transport. See [shared interface protocol](../../INTERFACE.md). The Visual build is the recommended common development target. Existing file playback clients are unchanged.
