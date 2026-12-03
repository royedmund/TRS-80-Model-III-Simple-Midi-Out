# PICOOTG — native RP2350 USB MIDI host

PICOOTGTEST and PICOOTG share the register-based USB host driver derived from Dave Robins' MIT-licensed [usbmsc](https://github.com/evaderkrub/usbmsc/tree/13ad9c4671186c3cc94f2ac5fa1ae935324d3607). See [license](firmware/LICENSE-usbmsc).

| Target | Status |
|---|---|
| PICOOTGTEST v0.2 | 32 successful USB transfers, zero errors |
| PICOOTG v0.2.1 | Audible hardware playback reported |
| PICOOTG v0.2.2 | Current diagnostic source; hardware test pending |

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

## Optional visualiser build
` .\Build-PicoOTG.ps1 -Target Visual -Baud 19200 -Clean` builds PICOOTGV.uf2 from shared player source with optional MIDI activity telemetry. See [MIDITRAK](../../MIDITRAK/README.md) for protocol, compatibility and controls. Ordinary PICOOTG and Test builds do not enable this feature. Experimental; not hardware tested.
