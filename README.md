# TRS-80 Model III — Universal General MIDI player

**PICOMIDI v1.0 (experimental)** is the primary Pico 2-optimised player for the Model III RS-232 MIDI OUT interface. The original GMIDI v0.9 executable and Nano v0.5 firmware remain available for existing installations. GM1, GM2 and file-controlled MIDI 1.0 playback; SMF Format 0 and 1. No instrument remapping.

## Pico 2 optimised player (recommended development target)

[Download PICOMIDI.CMD](player/gmidi/PICOMIDI.CMD) (10,438 bytes; load 6000h–881Dh, entry 6000h). Import as PICOMIDI/CMD and run PICOMIDI from LDOS. Requires **Pico bridge firmware v1.1 or later** (not Nano or Pico v1.0). Default ENTER selects mode 6 (9600 baud, 25 Hz); modes 7/8/9 select the other clock/baud combinations. F/G/H initialisation, hybrid Format 1 RAM/SD conversion, 16-channel dashboard, CLEAR, BREAK and natural EOF return remain. Match the Pico baud profile.

PICOMIDI sends bounded bursts of up to eight timing intervals (267–320 ms nominal), compressing silent intervals into one two-byte command. The RP2350 expands and schedules them in its 16 KiB queue. Host remains paced by LDOS and the original 25/30 Hz resolution; this is not an unpaced upload or microsecond SMF parser. See [protocol, build and test results](player/gmidi/PICOMIDI.md). Legacy GMIDI v0.9 still works with the new bridge.

## Interface previews

The following green-monochrome 64 × 16 screen illustrations are based on GMIDI v0.9's source and software mock. They are not photographs or actual emulator screenshots. Example filenames and screen placement are illustrative; the dashboard uses a captured mock playback screen with the demo filename substituted for the mock's TEST.MID.

| FreHD file browser | Format 1 conversion |
| --- | --- |
| ![File browser](assets/interface/file-browser.svg) | ![Conversion prompt](assets/interface/format1-conversion.svg) |
| **Playback settings** | **16-channel playback dashboard** |
| ![Playback settings](assets/interface/playback-options.svg) | ![Playback dashboard](assets/interface/playback-dashboard.svg) |

Select a MIDI file using 1–9. For Format 1, ENTER/A attempts RAM conversion; S creates a new SD output after confirmation. At the playback settings prompt, ENTER repeats the selected mode. CLEAR during playback returns to the directory, and BREAK exits to LDOS.

## Downloads and installation

- [GMIDI.CMD](player/gmidi/GMIDI.CMD) — 10,396 bytes; load 6000h–87F3h, entry 6000h.
- **[GMIDI Pico 2 v1.1 firmware and build guide](player/gmidi/firmware/GMIDI_PICO2/README.md)** — native Pico SDK C++ for RP2350; 9600/19200 build targets, dual hardware UARTs, 4 KiB RX ring and 16 KiB playback FIFO. Source and 17 host tests available; [UF2 build workflow](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions) (target status reported by Actions).
- [Original Nano v0.5 firmware (legacy)](player/gmidi/firmware/GMIDI_NANO/GMIDI_NANO.ino) — unchanged; classic ATmega328P and NeoSWSerial.
- [Z80 source](player/gmidi/GMIDI.ASM), [assembler](player/gmidi/build.py), [software regression](player/gmidi/test_gmidi.js).

Use Model III with 48 KB, LDOS 5.3.1 and FreHD. Import CMD in binary as GMIDI/CMD, place .MID files on FAT SD card, run GMIDI. Select a file, then press ENTER to play. The first ENTER uses file-controlled initialization, RAW 9600 and 25 Hz; after choosing another mode or initialization, ENTER repeats those settings until exiting GMIDI. Format 1 prompts for conversion; ENTER tries RAM first. Power-cycle bridge before first test. Start with RAW 9600, matching 25/30 Hz LDOS clock. No receiver detection.

## Primary hardware — Pico 2

![Pico 2 RS-232 MIDI OUT](hardware/pico2-midi-out.svg)

TRS-80 TXD → 3.3 V MAX3232 → Pico GP1/UART0 RX; GP4/UART1 TX → 5 V 74AHCT125 → DIN MIDI OUT. Do not reuse the Nano's direct 5 V GPIO output circuit on Pico. See [wiring and SDK build instructions](player/gmidi/firmware/GMIDI_PICO2/README.md) and [Pico 2 BOM](hardware/pico2-bom.csv).

### Breadboard layout illustration

> **Illustrative only — not a validated wiring diagram.** The generated image contains incorrect physical pin positions and some incorrect 74AHCT125 pin labels. Do not wire the circuit from the picture. Follow the [pin-by-pin wiring table](player/gmidi/firmware/GMIDI_PICO2/README.md#hardware) and the component datasheets instead. In particular, Pico GP1 is physical pin 2, GP4 is pin 6, 3V3 OUT is pin 36 and VBUS is pin 40. On the 74AHCT125, output 1Y is pin 3; unused /OE pins are 4, 10 and 13, unused inputs are 5, 9 and 12, and unused outputs are 6, 8 and 11. Verify MAX3232 R1OUT and DIN socket pin numbering before applying power.

<details>
<summary>Show conceptual breadboard illustration (image upload pending)</summary>

![Conceptual Pico 2 MIDI OUT breadboard illustration — not a wiring reference](hardware/trs_80_to_midi_interface_wiring_guide.png)

</details>

## Legacy hardware — original Nano

![RS-232 MIDI OUT prototype](hardware/minimal-midi-out.svg)

TRS-80 DB25 TX pin 2 to MAX3232 R1IN; pin 7 signal ground. R1OUT to Nano D10; Nano D1 hardware TX at 31250 baud to MIDI OUT via 220 ohm to DIN pin 5, +5 V via 220 ohm to pin 4, output ground to pin 2. Pins 1/3 unconnected. Verify connector numbering and module voltage ratings; never feed RS-232 voltage directly into Nano. Prototype direct TX driver, not electrically certified. No MIDI IN. Disconnect MIDI during firmware upload.

## Playback menu

| Key | Function |
| --- | --- |
| ENTER | Play with last selected mode and initialization (initial default: mode 2, file-controlled) |
| F | File-controlled initialisation (initial default; no injected GM reset) |
| G | GM1 System On |
| H | GM2 System On |
| 2 / 3 | RAW 9600, 25 / 30 Hz |
| 4 / 5 | Buffered 9600, 25 / 30 Hz |
| 6 / 7 | MIDI Clock 9600, 25 / 30 Hz |
| 8 / 9 | Experimental MIDI Clock 19200, 25 / 30 Hz; use matching 19200 Pico UF2 target or Nano HOST_BAUD |
| CLEAR | Stop and return to current file list |
| BREAK | Stop and exit to LDOS |
| End of song | Automatically return to current file list |

The playback screen shows file, original format, track count, selected initialisation, channel program/bank/peak velocity, baud, tick frequency, clock setting, source and PPQN. Select G or H only when the receiver supports the mapping. File resets can still change the mapping. For hybrid native/GM2 music on Roland GAIA SH-01, set its native channel to the native part (e.g. channel 1); 15 PCM parts remain. SC-55 uses GM1/GS rather than GM2.

## File handling and limitations

Format 0 streams directly. Format 1 merges up to 16 tracks: ENTER/A automatic RAM first (S confirmation if fallback needed), R RAM only, S SD creates /GMIDOUT.MID (never overwrites). Back up SD before conversion, remove incomplete output after interrupted conversion. RAM depends on LDOS HIGH$ and stack; SD conversion limited to 65535 input/output bytes. PPQN only, max individual delta/length 65535. No Format 2, SMPTE division, MIDI 2.0 UMP, arbitrary or split SysEx. Channel events and bank selections preserved; validated complete GM1/GM2 On/Off, broadcast master volume/fine tuning and restricted checksum-valid GS DT1 pass through. Other SysEx skipped. No guarantee that every standard MIDI file is playable, especially dense files or device-specific patches. Clock frames max 127 bytes. Serial 9600 8N1 ceiling is 960 bytes/s before protocol overhead. No ACK or flow control.

## Standard demo files

Four original short instrumental diagnostic files, all using standard GM mappings (channels 2–6 and 10; channel 1 unused).

| Mapping | Format 0 | Format 1 |
| --- | --- | --- |
| GM1 | [GM1FMT0.MID](player/gmidi/demos/GM1FMT0.MID) | [GM1FMT1.MID](player/gmidi/demos/GM1FMT1.MID) |
| GM2 | [GM2FMT0.MID](player/gmidi/demos/GM2FMT0.MID) | [GM2FMT1.MID](player/gmidi/demos/GM2FMT1.MID) |

Each contains its own system-on message and melodic/percussion bank, programs and notes. Test with F and RAW first.

## Serial recovery

Both bridges support FE; the original Nano v0.5 uses FE to purge pending data, stop clock, terminate partial SysEx and silence all channels without resetting GM mapping or rebooting. The host sends FE before each song and on CLEAR, waits 20 nominal ticks (0.67–0.80 s) with a finite fallback, and reopens the directory after successful FreHD CLOSE. UART timeout on CLEAR preserves browser return; a failed CLOSE prevents unsafe reopen. Old firmware must be replaced: its FE behavior differs. FC is abort; FD/F9 legacy buffered start, F8 tick, FA drain; F6 + rate starts framed clock, F1 six tempo nibbles, F2/F3 length and payload. Private tokens never forwarded as musical bytes.

## Build and test

Pico 2: see the [native firmware build guide](player/gmidi/firmware/GMIDI_PICO2/README.md) using the [official Pico SDK](https://github.com/raspberrypi/pico-sdk). 17 desktop engine tests passed for v1.1. PICOMIDI passed 30 Z80/FreHD mock checks, including byte-identical expanded wire and tick totals versus GMIDI v0.9. Target compile status is reported by Actions; physical validation remains pending. GMIDI.CMD and the original Nano source are unchanged.


From player/gmidi: `python build.py`, then `node test_gmidi.js`. 87 restricted software checks passed: 72 combinations of playback path, initialisation and transport including EOF return, four CLEAR/restart modes, UART failure, frozen guard, default file-controlled startup, four consecutive-song directory tests, explicit BREAK, ENTER repeat, ENTER automatic RAM conversion and changed-only dashboard assertions. Twelve further full-demo comparisons across modes 2, 6 and 8 matched v0.8 serial output and tick positions exactly. Previous CMD reproduced byte-for-byte; new load records round-tripped. Prior hardware reports of no audio and CLEAR failure are not yet confirmed fixed on physical hardware. Nano v0.5 firmware is unchanged; no AVR rebuild or new physical test was performed. No cycle-accurate timing or actual SD writes tested.

## Credits

MIT license. FreHD by Frédéric Vecoven ([project](https://www.vecoven.com/trs80/trs80.html), [source](https://github.com/fvecoven/FreHDv1)); George Phillips for TRS-80/FreHD browser and reader references; Timothy Mann for EXPORT2 references; SlashDevin for NeoSWSerial (external dependency). [MIDI specifications](https://midi.org/). Original Git history retained; discontinued implementations are not part of the current branch.

### v0.8 — End-of-file return

Physical feedback showed Mode 9 ending normally at LDOS rather than returning to the browser. Natural EOF now sends the existing RAW cleanup or buffered final/drain marker, then returns to the same directory after a successful close. Buffered EOF includes a bounded 20-tick tail guard (not an acknowledgment). CLEAR remains immediate cancellation, BREAK exits; failures can still exit safely. Firmware v0.5 is unchanged. Mode 9 requires HOST_BAUD=19200, not the default 9600. Physical retest pending.

### v0.9 — Performance and operation

- Fast 32-bit track budget decrement: update just the low byte unless it borrows, preserving the original full-length validation.
- Check keyboard at each event, sector refill and budget borrow instead of every input byte; long payload skips still poll at least once per 256 playback bytes. UART timeout and existing CLEAR/EOF safety retained.
- Use a frame write cursor instead of recomputing each payload address and saving BC. Framing, running status and 127-byte cap unchanged.
- Only changed channel fields are converted to text and written to video RAM. Keep all 16 channels and peak decay. Shared title/mode templates replace duplicated 64-byte rows; remove unused blanking routine. No new Nano protocol, firmware or wiring changes.
- ENTER repeats the selected init/mode until GMIDI exits. First launch retains the conservative mode 2 default. ENTER/A tries RAM for Format 1; SD creation still needs explicit S.

The CMD is 300 bytes smaller; loaded image is 296 bytes smaller (RAM arena moves from 891Ch to 87F4h). The physical UART ceiling is unchanged: 960 or 1920 host bytes/s before protocol overhead. No claims of doubled throughput or real latency improvement. See [benchmark notes](player/gmidi/PERFORMANCE.md) for reproducible mock counts. CLEAR still resets transport and silences channels without changing receiver mapping, as in v0.8; F/G/H controls startup.
