# Original synthesizer demos

Copy the desired subfolder to FreHD SD. All six files are SMF Format 1, 96 PPQN, original compositions, with 8.3 filenames. No player/firmware changes. Generated with Node.js: `node Demos/generate.js`.

| File | Target | Approx. musical duration | Features |
|---|---|---|---|
| [SKYLINE.MID](SC55/SKYLINE.MID) | SC-55 | 77 s | cinematic piano, bass, strings, brass, drums, stereo and effects |
| [AFT-HOUR.MID](SC55/AFT-HOUR.MID) | SC-55 | 69 s | jazz electric piano, upright bass, alto sax, strings, drums |
| [AWMTOUR.MID](EMT10/AWMTOUR.MID) | EMT-10 | 110 s | all 12 native voices in successive four-bar sections |
| [MOONLIT.MID](EMT10/MOONLIT.MID) | EMT-10 | 101 s | slow piano, electric piano, strings and choir |
| [NEON.MID](GAIA/NEON.MID) | GAIA | 65 s | native patch arpeggio, modulation, pitch bend, CC71/74 experiments |
| [HORIZON.MID](GAIA/HORIZON.MID) | GAIA | 65 s | PCM synth lead, bass, pad and electronic percussion |

## Setup
SC-55: use GM/GS-compatible mode. CC91 and CC93 vary reverb and chorus send; no proprietary SysEx.

EMT-10: set receive channel 1, enable program/control changes, normal note grouping, disable bass split. Native program values 0–11, one voice at a time, no more than four simultaneous notes except sustain on piano (up to eight). Choose 8-note sustained mode or 4-note mode for richer detuned voices. Voice Variator Bright/Mellow/Fast/Slow can be adjusted manually; Yamaha proprietary SysEx is not forwarded by current firmware. Automatic GM1 reset is not intended for this pre-GM device; expected to be ignored, not hardware verified. No GM percussion or GM program assumptions.

GAIA NEON: set synth receive channel 1 and manually select a suitable saw/lead patch; enable reception of controllers, use front-panel effects to taste. No program changes in this file. CC71/74 response depends on selected patch/implementation; use front-panel filter if not responsive. HORIZON: enable PCM GM parts, set virtual analogue part to channel 1, use channels 2–4 and 10 for PCM. No GM2 reset or proprietary SysEx required. The firmware automatically sends GM1 reset; verify actual device mode. Use separate device connections.

The arrangements are intentionally moderate density but simultaneous events may reveal scheduler lateness. All note pairs, track lengths, explicit end-of-track and size limits checked programmatically before commit. Physical audio not tested. Musical durations exclude initial/final silence.

## References
- [SC-55 manual](https://cdn.roland.com/assets/media/pdf/SC-55_OM.pdf), MIDI implementation p.75.
- [EMT-10 manual](https://ru.yamaha.com/files/download/other_assets/2/320652/EMT10E.PDF), voice numbers and modes.
- [GAIA manual](https://static.roland.com/assets/media/pdf/SH-01_OM.pdf), MIDI settings and implementation; [Roland GM parts guidance](https://support.roland.com/hc/en-us/articles/201973589-GAIA-SH-01-How-to-Turn-Off-the-GM-Parts).

Original music generated for this project with ChatGPT Plus.
