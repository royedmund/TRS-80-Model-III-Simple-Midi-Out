# PICOMIDI v1.1 — Pico 2 burst player (experimental)

Native Z80 LDOS player for TRS-80 Model III / FreHD, using Pico bridge v1.2. [Download PICOMIDI.CMD](PICOMIDI.CMD) (10,750 bytes, 6000h–8951h, entry 6000h, RAM arena 8952h). Import as PICOMIDI/CMD, run PICOMIDI. Existing [GMIDI.CMD v0.9](../Shared/GMIDI.CMD) and Nano v0.5 are retained byte-for-byte.

## Operation

ENTER uses mode 6 initially; other settings are remembered during the session. F/G/H select file-controlled, GM1, GM2 startup. Format 0 streams directly; Format 1 uses existing RAM/SD conversion. S requires a new /GMIDOUT.MID; never overwrite existing SD files. CLEAR resets bridge and returns to current directory; BREAK exits; EOF returns to current directory. The original 16-channel dashboard and filename, format, source and mode display are retained.

| Mode | Host baud | Tick rate |
| --- | ---: | ---: |
| 6 (default) | 9600 | 25 Hz |
| 7 | 9600 | 30 Hz |
| 8 | 19200 | 25 Hz |
| 9 | 19200 | 30 Hz |

Match the actual LDOS clock and the Pico UF2 baud profile. Only use PICOMIDI with Pico burst firmware v1.2 with CTS wired; original Nano or Pico v1.0 does not recognise its start rate. CTS checked per byte (P toggles polarity), bounded wait. No automatic bridge detection or acknowledgment in burst mode; see [PICOFILE](PICOFILE.md) for ACK/native files. Use the standard GMIDI v0.9 for Nano or ordinary modes.

## Pico-specific transport

The original F6 start command is followed by 59h (25 Hz) or 5Eh (30 Hz) to distinguish the new protocol. F4 + count 1–8 represents that many empty normal timing frames. A burst consists of one nonempty F2 group plus up to seven silent groups, or up to eight silent groups if no music is pending. F1 tempo, F2/F3 frame and final frame, FC abort, FE reset unchanged. The Pico expands runs into internal F8 timing markers only after validating the count and queue capacity. Incomplete run commands do not commit groups, and invalid counts fail closed. Standard start 19h/1Eh remains supported by v1.2, F4 run is not accepted in standard framed mode.

Z80 still parses SMF events, merges Format 1 as needed and computes LDOS timing. It sends each bounded burst before waiting for the corresponding local clock intervals, maintaining keyboard polling and dashboard refreshes. Up to eight nominal intervals (320 ms at 25 Hz, about 267 ms at 30 Hz) can be sent ahead, not an entire unpaced file. The Pico's 4095-usable-byte receive ring and 16 KiB playback FIFO absorb bursts; generated MIDI Clock and scheduled output run on RP2350 hardware UARTs. Default initial lead 80 ms retained. Burst high-water threshold 12, and no low-water +200 µs slew. Standard GMIDI scheduling remains unchanged. Absolute timing still depends on physical clocks, UART bandwidth and queue behavior. CTS wiring is required; see [current hardware](hardware/pico2-bidirectional.md). No MIDI IN, no change to 127-byte maximum musical frame payload, no increase in physical baud ceiling or reduction in 25/30 Hz musical event quantisation.

## Measured software results

Restricted Z80/FreHD mock, always-ready UART. All bytes count host serial transport and music (including start, reset and EOF), not DIN throughput. Complete expanded serial streams, tempo records, event grouping and nominal tick totals exactly equal standard GMIDI across 24 cases (four demos, four modes, RAM and SD paths for Format 1) and four long-rest cases. CLEAR/ENTER restart and BREAK inside burst also passed (30 total checks). Six additional CTS tests passed (36 checks total); desktop Pico engine/flow tests passed 23 cases. Original Nano untouched.

| Fixture | Tick rate | Original host bytes | Pico burst bytes | Reduction |
| --- | --- | ---: | ---: | ---: |
| Each GM1/GM2 demo | 25 Hz | 818 | 428 | 47.7% |
| Each GM1/GM2 demo | 30 Hz | 932 | 432 | 53.6% |
| Long rest / tempo change | 25 Hz | 374 | 76 | 79.7% |
| Long rest / tempo change | 30 Hz | 444 | 84 | 81.1% |

Instruction counts on Format 0 demo: 172,065 to 165,234 (25 Hz mode 6; 4.0% reduction); 196,088 to 187,174 (30 Hz mode 7; 4.5%). Mock counts are not CPU cycles, audio latency or real hardware throughput. Dense simultaneous groups do not compress; RS-232 960/1920 bytes/s raw ceiling remains. The player still waits locally for each nominal interval so user controls stay responsive. Recovery can still cut synth tails, and the one-way interface cannot confirm bridge completion.

## Build

One maintained source GMIDI.ASM; checked exact source transformations in build_pico.py generate PICOMIDI.ASM. Generated assembly and binary are committed for inspection and convenience. Use Python 3 and Node.js:

```sh
python build.py
python build_pico.py
python build.py PICOMIDI
node test_gmidi.js
node test_pico.js
```

Rebuild both bridge UF2 profiles with official Pico SDK 2.2.0 via [Actions](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions) or the [native SDK instructions](firmware/GMIDI_PICO2/README.md). All four RP2350 firmware profiles compiled, passed UF2 structural validation and were packaged successfully with the CMD files and SHA-256 checksums in [build 46267995254](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46267995254). [Download firmware package (GitHub sign-in may be required)](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions/runs/46267995254/artifacts/15311924658). The workflow also reproduced all three Z80 CMD files and passed 87 GMIDI, 36 PICOMIDI and 13 PICOFILE mock checks, 23 Pico engine/flow cases and native parser/upload tests. Hardware playback, CTS polarity and actual MIDI timing remain unverified. For later builds see [Actions](https://github.com/royedmund/TRS-80-Model-III-Simple-Midi-Out/actions). Physical playback, FreHD write and jitter not measured. No claims of hardware verification.
