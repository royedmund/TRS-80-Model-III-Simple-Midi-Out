# TRS-80 Model III — MIDIPLAY & PICOOTG

General MIDI Level 1 playback on a 48 KB TRS-80 Model III running LDOS 5.3.1 with FreHD. The Raspberry Pi Pico 2 acts as a native USB MIDI host and real-time MIDI coprocessor.

First audible end-to-end playback reported on 3 December 2026 with PICOOTG v0.2.1, a LEKATO USB MIDI adapter and Roland SC-55. The current v0.4 firmware adds live MIDI for games and native score players to the v0.2.2 diagnostic source; the Visual target also supports MIDITRAK telemetry. This new firmware is not yet cross-compiled or hardware verified. Preserve the working UF2; see the [working baseline](Pico2/OTG/WORKING-BASELINE.md) for the exact source revision.

## Architecture

```mermaid
flowchart TD
    SD["FreHD / SD card"] --> TRS["TRS-80 Model III · Z80 · LDOS 5.3.1<br/>MIDIPLAY / MIDITRAK / live MIDI clients"]
    TRS <-->|"RS-232 · 19200 baud · 8N1"| MAX["MAX3232 · 3.3 V level converter"]
    MAX <-->|"UART1 · GP4 TX / GP5 RX"| PICO["Raspberry Pi Pico 2 · RP2350<br/>SMF parser · buffering · MIDI scheduler"]
    POWER["Regulated external 5 V"] -->|"VBUS pin 40"| PICO
    PICO -.->|"UART0 debug · 115200 baud"| FT["Optional FT232 → PC"]
    PICO -->|"Native micro USB host / OTG"| LEK["LEKATO USB MIDI 1.0 adapter"]
    LEK -->|"DIN MIDI OUT → MIDI IN"| SC["Roland SC-55 / GM sound module"]
```

Original MIDI files are uploaded read-only in 128-byte CRC16-protected blocks. The Pico validates and schedules SMF Format 0/1 (PPQN), up to 64 tracks and 256 KiB per file. All 16 MIDI channels, tempo changes, running status and automatic GM1 reset are supported. Selected complete universal SysEx is forwarded; unsupported SysEx is counted and skipped. Formal GM1 compliance is not claimed.

## Build and use

- [MIDIPLAY.CMD](MIDIPLAY/MIDIPLAY.CMD) — 3,270-byte LDOS executable; [source and player guide](MIDIPLAY/README.md).
- [PICOOTGV, PICOOTG and PICOOTGTEST](Pico2/OTG/README.md) — firmware, wiring, Windows 11 build and diagnostics.
- [Known-working firmware checkpoint](Pico2/OTG/WORKING-BASELINE.md).
- [Original synthesizer demonstration collection](Demos/README.md) — Roland SC-55, Yamaha EMT-10 and Roland GAIA SH-01.

Windows 11, Python 3 and Pico SDK 2.3.0:

```powershell
git pull --ff-only origin main
python .\MIDIPLAY\build.py
cd .\Pico2\OTG\firmware
.\Build-PicoOTG.ps1 -Target Test -Baud 19200 -Clean
.\Build-PicoOTG.ps1 -Target Visual -Baud 19200
```

Back up the known-working UF2 before a clean build. Test PICOOTGTEST.uf2 before flashing the common PICOOTGV.uf2. The standalone test does not accept MIDIPLAY uploads. The Player target is available for file/live playback without visual telemetry; it is built from the same firmware source.

## MIDITRAK — graphical MIDI player (experimental)

[MIDITRAK/CMD](MIDITRAK/MIDITRAK.CMD) plays full original MIDI files, with 16-channel block-graphics activity meters using optional PICOOTGV firmware. Existing MIDIPLAY and PICOOTG remain supported; no editing or conversion. [Build and controls](MIDITRAK/README.md).

## Shared interface for all Model III MIDI projects

[Live MIDI and file playback protocol](INTERFACE.md). The central firmware now has an experimental v0.4 live MIDI mode for games and native score players; use the Visual build for a single firmware with file playback, live audio and MIDITRAK telemetry. Older hardware implementations are not supported. The [migration checkpoint](INTERFACE.md#project-migration-checkpoint--3-december-2026) records the related repository revisions and outstanding build/testing requirements. Use 8.3 filenames for all files transferred to LDOS.

## Hardware — Pico 2 native USB MIDI host

The only supported development hardware is the Pico 2 native USB host interface. The MAX3232 converts RS-232 voltage levels to 3.3 V UART logic in both directions. The LEKATO adapter provides the physical DIN MIDI interface; no additional DIN driver transistor or optocoupler is needed on the Pico board.

### Circuit diagram

![Pico 2 RS-232 to USB MIDI circuit schematic](Pico2/OTG/pico2-midi-schematic.svg)

[Open full-size schematic (SVG)](Pico2/OTG/pico2-midi-schematic.svg). The bare MAX3232 construction option is a reference design, not a newly hardware-tested assembly. A suitable MAX3232 module already contains its charge-pump components.

### RS-232 and UART wiring

| Model III DB25 (DTE) | DB9 DTE equivalent | MAX3232 pin | Pico 2 header |
|---|---|---|---|
| 2 — TXD | 3 | 13 — R1IN | — |
| 3 — RXD | 2 | 14 — T1OUT | — |
| 7 — signal GND | 5 | 15 — GND | 8 — GND |
| — | — | 12 — R1OUT (TTL TX) | 7 — GP5 / UART1 RX |
| — | — | 11 — T1IN (TTL RX) | 6 — GP4 / UART1 TX |
| — | — | 16 — VCC | 36 — 3V3 OUT |

DB9 values are DTE signal equivalents, not an assertion about a particular module connector's wiring. Verify cable continuity, connector numbering and module TX/RX direction; some modules label pins from the opposite device's perspective. No RTS/CTS is used. Keep the grounds common.

### MAX3232 charge pump (bare IC)

| Reference | Value at 3.3 V | Connection |
|---|---|---|
| C1 | 100 nF ceramic | Pin 1 (C1+) to pin 3 (C1−) |
| C2 | 100 nF ceramic | Pin 4 (C2+) to pin 5 (C2−) |
| C3 | 100 nF ceramic | Pin 2 (V+) to GND |
| C4 | 100 nF ceramic | Pin 6 (V−) to GND |
| C5 | 100 nF ceramic | Pin 16 (VCC) to pin 15 (GND) |

Use non-polarised capacitors close to the IC; verify the required capacitance and voltage rating against the actual manufacturer's datasheet. Tie unused T2IN (pin 10) to GND; unused T2OUT (7) and R2OUT (9) are not connected. R2IN (8) may be tied to GND for this design. Do not short the charge-pump outputs V+ or V− directly to ground.

### Power and optional diagnostic UART

| Pico 2 physical pin | Function | Connection |
|---:|---|---|
| 1 | GP0 / UART0 TX | FT232 RXD (3.3 V logic) |
| 3 | GND | FT232 GND |
| 6 | GP4 / UART1 TX | MAX3232 TTL RX / T1IN |
| 7 | GP5 / UART1 RX | MAX3232 TTL TX / R1OUT |
| 8 | GND | MAX3232 GND |
| 36 | 3V3 OUT | MAX3232 VCC |
| 38 | GND | External 5 V supply negative |
| 40 | VBUS | External regulated +5 V |
| Micro USB | Native USB host | OTG adapter → LEKATO |

FT232 TXD and power pins remain disconnected. The FT232 is optional and is powered from its own PC USB connection. Use a regulated 5 V supply with adequate current for both Pico and USB peripheral; the Pico VBUS pin is directly connected to micro USB VBUS.

> [!WARNING]
> Never connect RS-232 voltage directly to Pico GPIO. Power the MAX3232 from 3V3 OUT, not 5 V. Disconnect external VBUS power and the OTG adapter before connecting the Pico to a PC for BOOTSEL flashing. Disconnect the PC before reconnecting external VBUS and OTG. Do not parallel two 5 V sources.

### Micro USB OTG adapter

```text
  Micro USB plug (Pico 2)                USB-A female (LEKATO)
  1  VBUS (+5 V)  ---------------------- 1  VBUS (+5 V)
  2  D−           ---------------------- 2  D−
  3  D+           ---------------------- 3  D+
  4  ID           ----+
  5  GND          ----+----------------- 4  GND
```

The ID-to-GND link is the conventional OTG host adapter wiring; the Pico firmware selects native host mode. A standard four-wire micro USB cable may not expose ID. Typical colours are red VBUS, white D−, green D+, black GND, but verify continuity and polarity instead of relying on colours. Keep the data pair short and together. Connect the USB MIDI adapter's DIN output to the synthesizer's MIDI IN.

### Bill of materials

| Reference | Component | Qty |
|---|---|---:|
| U1 | MAX3232 IC or 3.3 V-compatible module | 1 |
| U2 | Raspberry Pi Pico 2 (RP2350) | 1 |
| C1–C5 | 100 nF ceramic capacitors (bare IC only) | 5 |
| J1 | RS-232 cable / connector | 1 |
| J2 | Regulated external 5 V DC supply | 1 |
| J3 | Micro USB OTG to USB-A female adapter | 1 |
| MIDI | LEKATO USB MIDI 1.0 adapter | 1 |
| DEBUG | FT232 USB–TTL adapter, 3.3 V logic (optional) | 1 |

### Firmware configuration

| Parameter | Setting |
|---|---|
| MCU | RP2350 |
| TRS-80 UART | UART1, GP4 TX / GP5 RX |
| Serial speed | 19200 baud (9600 alternative build; both ends must match) |
| Serial format | 8N1 |
| Hardware flow control | None |
| Diagnostic UART | UART0, GP0 TX, 115200 baud, 8N1 |
| USB | Native USB host, USB MIDI 1.0 |
| File playback | GM1, SMF Format 0/1 PPQN |
| Common development firmware | PICOOTGV v0.4 (experimental, build/hardware validation pending) |
| Known-working firmware | PICOOTG v0.2.1 (file playback checkpoint) |

References: [Pico series documentation](https://www.raspberrypi.com/documentation/microcontrollers/pico-series.html), [MAX3232 datasheet](https://www.ti.com/lit/ds/symlink/max3232.pdf), [Model III serial interface manual](https://www.manualslib.com/manual/1019647/Radio-Shack-Trs-80-Model-Iii.html?page=26), and [PICOOTG wiring and build guide](Pico2/OTG/README.md).

## Development priorities

Repeatable startup, complete-song testing, playback timing and throughput, USB MIDI input. MIDI IN currently supports endpoint discovery only. Historical implementations remain in Git history, outside the supported source tree.

## Credits

- Project development and physical hardware testing by Roy Edmund Antaw.
- **ChatGPT Plus (OpenAI)** — collaborative software design, Z80 assembly, Pico firmware development, debugging and documentation assistance.
- Dave Robins — native USB controller driver derived from [usbmsc](https://github.com/evaderkrub/usbmsc); [MIT notice](Pico2/OTG/firmware/LICENSE-usbmsc).
- Frédéric Vecoven — [FreHD](https://github.com/fvecoven/FreHDv1); George Phillips — FreHD reader references; Timothy Mann — EXPORT2.
- MIDI Association — [General MIDI specifications](https://midi.org/general-midi).

MIT licensed; see [LICENSE](LICENSE).
