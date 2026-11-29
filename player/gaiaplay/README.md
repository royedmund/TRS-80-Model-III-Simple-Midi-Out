# GAIAPLAY v0.1 — Roland GAIA SH-01 GM / GM2 player

Native Z80 experimental edition derived from GMIDI v0.6 for TRS-80 Model III, LDOS 5.3.1, 48 KB and FreHD. [GAIAPLAY.CMD](GAIAPLAY.CMD) (10,703 bytes) loads 6000h–8922h, entry 6000h. Import as GAIAPLAY/CMD in binary mode; type GAIAPLAY.

## MIDI format and startup selection

Format 0 streams from the FAT SD card; Format 1 merges up to 16 tracks using A automatic, R RAM or S SD (new /GMIDOUT.MID, never overwrite). See [GMIDI limits and SD safety](../gmidi/README.md). Back up the SD card for conversion. PPQN only; no Format 2 or SMPTE. GM1 and GM2 are receiver sound mappings, independent of SMF format.

After file selection/conversion choose G/g for GM1 System On, H/h for GM2 System On (default), or F/f for file-controlled startup (no injected reset). Then select transport 2–9. Startup mode defaults to GM2 for every new file; dashboard shows the selected startup mode. GM1/GM2 sends F0 7E 7F 09 01/03 F7 through the active transport and allows four nominal tick intervals including the first reset interval (133–160 ms). Original file resets, admitted SysEx and all channel messages remain intact; a later file reset can change the mode. No automatic instrument remapping. File-controlled mode does not detect the synthesizer; use a file with its own reset or configure the receiver. CLEAR's existing Nano FE cleanup resets GM1; next selected startup setting applies. BREAK exits.

| Keys | Baud | Transport |
| --- | --- | --- |
| 2/3 | 9600 | RAW 25/30 Hz |
| 4/5 | 9600 | Legacy buffered 25/30 Hz |
| 6/7 | 9600 | Framed MIDI Clock 25/30 Hz |
| 8/9 | 19200 | Experimental framed clock with matching firmware |

Use [GMIDI Nano v0.4](../gmidi/firmware/GMIDI_NANO/GMIDI_NANO.ino) and existing MAX3232/D10 RX/D1 TX wiring; DIN OUT 31250 baud. Start with RAW 2 or 3 matching LDOS tick rate. Dashboard retains file, format, track count, transport, source, PPQN and 16 channel fields. Bank MSB/LSB, program, notes, controllers, RPN/NRPN, bend, percussion and supported GM/universal/GS SysEx are preserved.

## GAIA configuration

Roland documents GM1 and GM2 System On in its [MIDI implementation, p.3](https://static.roland.com/assets/media/pdf/SH-01_MI.pdf). Enable GM parts, receive program and bank changes; set native RX/TX CHANNEL to a channel unused in the song. The GAIA has 15 PCM parts plus one native VA part, not 16 GM parts. Songs using all 16 channels may not sound as intended. Use a dedicated instrument as startup messages are broadcast; start with volume low. See [owner manual p.43](https://static.roland.com/assets/media/pdf/SH-01_OM.pdf) and [GM parts setting](https://support.roland.com/hc/en-us/articles/201973589-GAIA-SH-01-How-to-Turn-Off-the-GM-Parts).

## Validation

74 software checks passed: 72 combinations of 3 startup settings × 3 playback paths (native 0, 1 RAM, 1 SD) × 8 transport settings, plus CLEAR GM1-to-GM2 and default GM2. Existing restricted Z80/FreHD mock CPU exercised actual assembled code, exact musical bytes, selected dashboard and file closure. Previous GMIDI v0.6 CMD reproduced byte-for-byte before building. CMD records round-tripped. Rebuild: `python build.py`. No physical GAIA/AVR/FreHD tests or cycle-accurate timing; original GMIDI and other players remain unchanged.
