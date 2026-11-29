# SC55PLAY v0.2.1 — Experimental Roland Sound Canvas fast-buffer player

TRS-80 Model III (48 KB), LDOS 5.3.1, FreHD native SD FAT filesystem, existing 9600-baud RS-232/MAX3232/Arduino Nano bridge to Roland SC-55 MIDI IN (31,250 baud). Pure MIDI output: no cassette percussion or cassette output writes. Derived from MIDISD v0.1 and earlier experimental playback optimisations. Original players remain unchanged.

**Prototype only:** rebuilt and exact-stream mock Z80/FreHD tests passed for both existing compositions. Compatible with the hardware-tested MIDISD v0.3 fast Nano sketch; SC55PLAY itself has not yet been tested on physical TRS-80/SC-55 hardware. No firmware change is required if the v0.3 fast sketch is already installed.

## Install and play

1. Back up the LDOS disk and FreHD SD card. Import SC55PLAY.CMD in binary mode as SC55PLAY/CMD. Loads 6000h–7577h, entry 6000h; ensure RAM region is free.
2. Copy SC55DEMO.MID or VELVET.MID directly to the FreHD SD card FAT root or folder, using short 8.3 filenames. No need to import MIDI files into a DOS disk image.
3. Connect the existing MIDI bridge to the SC-55 MIDI IN and stereo outputs to an amplifier or powered speakers. Start at low volume.
4. Run SC55PLAY without arguments. Select entries 1–9; N next page, R restart directory, U parent, BREAK exit.
5. Select 2 (raw 25 Hz) or 3 (raw 30 Hz), according to actual LDOS clock. Select 4 (buffered 25 Hz) or 5 (buffered 30 Hz) using the [shared v0.3 fast Nano firmware](../firmware/serial_to_midi_fast/serial_to_midi_fast.ino); test raw first. Do not use the checked F4/F5 v0.2 protocol or transparent firmware in buffered modes.
6. During playback, CLEAR stops the current song and reopens the same SD directory at page 1. Select another file and choose a playback mode again. BREAK exits to LDOS, as does natural end-of-track. Raw cleanup sends pedal release, All Notes Off and All Sound Off on all 16 channels.

## Shared Nano buffering

Use exactly the existing MIDISD v0.3 fast firmware; no separate Roland sketch. D10 RX at 9600 8N1, D1 hardware TX at 31250. The 512-byte FIFO stores complete timing groups; 160 ms nominal lookahead, occupancy-based clock slew and rebuffer/resume after short input delays. D13 flashes while buffering, steady on fault, off idle/raw. FD starts 25 Hz; F9 starts 30 Hz; F8 advances one LDOS tick; FA drains at EOF; FC aborts on BREAK. These markers are not forwarded to MIDI OUT. All 16 channels and running status remain supported. The firmware releases pedals and explicitly tracked notes, then CC123 on used channels plus channel 1. Raw SC55PLAY cleanup still also sends CC120; buffered cleanup does not, so release tails can remain. No ACK/retry or flow control; the link cannot guarantee recovery from corrupt/missing bytes. The nominal 9600-baud ceiling is 960 bytes/s before 25 or 30 marker bytes/s and Z80 overhead. GS checksum validation is separate from transport CRC and remains enabled. CLEAR during playback or after opening a file returns to the current SD directory, cancelling buffered music via FC or performing raw panic, closing the file and restoring FreHD I/O before reopening. BREAK has priority over CLEAR, including a latched BREAK during cleanup. CLEAR is ignored in the browser. A failed CLOSE or UART timeout does not reopen the directory. Natural EOF and BREAK return to LDOS. No additional instructions execute on the ordinary no-key polling path.

## Support and limitations

- SMF format 0, one MTrk, six-byte header, PPQN 1–32767, 32-bit track length (no former 64 KB track ceiling). Individual delta and meta/SysEx length VLQs remain limited to 65535. Format 1/2 and SMPTE not supported.
- All seven channel voice message classes, all 16 channels including drums on 10. Independent input/output running status. No Yamaha instrument mapping or cassette output.
- Whole GM System On and Roland GS DT1 messages (manufacturer 41h, model 42h, command 12h, device 00h–1Fh, address high byte 40h or 41h, valid 7-bit payload and checksum). Maximum 128-byte F0 payload including F7. Other SysEx and F7 continuations skipped. Two nominal timer ticks added after admitted SysEx. Use trusted files: GS writes can change settings; both demos contain explicit GS reset using device byte 10h.
- Dashboard displays last requested program, CC0 bank and peak Note On velocity for each of 16 channels, not hardware readback or active voice count. The per-byte hexadecimal TX monitor is removed, and dashboard updates occur only during timing waits, at most every three LDOS ticks.
- FreHD read-only native file commands, 255-byte buffer; no firmware changes. Timer resolution 25/30 Hz. Dense songs may exceed RS-232 throughput or overflow the Nano FIFO.

## Original compositions

| File | Style | Duration | Tempo |
|---|---|---|---|
| SC55DEMO.MID | All 16 channels across contrasting ensembles, GS reset, banks, stereo effects | 36.5 s | 120 BPM |
| VELVET.MID | VELVET STATIC: moody alternative rock with 12 parts, layered guitar, piano, bass, pads, choir, drums and atmospheric effects | 106.25 s | 96 BPM |
| [IGNITN16.MID](IGNITN16.MID) | IGNITION 16: upbeat rock, all 16 channels and 128 GM capital tones | 237.474 s | 136–148 BPM |

VELVET uses GS Hall 2 and Chorus 3, independent pan, expression, pitch bend, modulation and reverse cymbal transitions. Score limits held notes to nine to leave headroom for the original SC-55's 24 partials. Actual release tails and partial usage require listening tests.

### IGNITION 16 — Full Throttle

Original E minor rock showcase, 145 bars including setup, intro and finale. Dedicated bass (channel 1), power chords (2), electric piano (3), standard drums (10), and rotating solos across channels 4–9 and 11–16. All 128 GM capital tones featured in order, not every GS variation or alternate drum kit. Includes GS reset (device ID 10h), channel volume, stereo pan, reverb/chorus sends, modulation and pitch bend. The reset may change existing sound module settings.

SMF format 0, 96 PPQN, 42,477 bytes, 5,457 note-ons, peak eight logically held notes. Copy the FAT 8.3 filename to the FreHD SD card and run SC55PLAY v0.2.1, choosing mode 4 (25 Hz) or 5 (30 Hz) to match LDOS. Use the shared fast Nano v0.3 firmware. CLEAR returns to the browser and BREAK exits. Start with low volume.

Validation: the MIDI was independently parsed; all 128 programs and 16 channels are present, with no overlapping same-pitch keys or unmatched offs. Modeled SC55PLAY streams at both rates passed actual Nano firmware host tests (30,685 musical bytes each, peak FIFO 43/512, zero underruns); 100 ms input delay and UART backpressure were simulated. Peak modeled rolling one-second traffic including markers was 197 bytes at 25 Hz and 200 at 30 Hz. Actual assembled Z80 playback of this composition, physical SC-55 audio and partial use remain unverified. Held MIDI notes do not account for release tails or multi-partial tones.

## Build and validation

Python 3 standard library only: run `python build.py` in this directory to produce SC55PLAY.CMD and SC55PLAY.MAP. Run `node test_sc55.js` (Node.js 18+) to execute the assembled CMD in the restricted Z80/FreHD mock and generate four buffered `.wire` fixtures. From the player directory, compile `g++ -std=c++17 -O2 -Itests/mock tests/test_fast.cpp -o /tmp/test_fast` and run `/tmp/test_fast sc55play/*.wire` to test the actual Nano sketch against those fixtures. The Z80 tests were rerun for v0.2.1 including CLEAR/BREAK; the separate synthetic Nano stress test was run for v0.2 with unchanged firmware; the full cross-runtime demo replay command is provided for reproduction and has not been run here. See TESTS.txt and SHA256SUMS.txt. Physical hardware, actual audio, timing and FreHD bus/directory handling are unverified.

## Next steps

Native Format 1 playback, longer individual VLQs, finer timing, bandwidth profiling, GS instrument names and channel activity/voice accounting.

## References and credits

Roland SC-55 Owner's Manual (1991), printed pp. 18–24, 40–41, 66–71 and 72–84. Inherited FreHD browser derives from George Phillips's TRSvid/GIF-CMD and Frederic Vecoven's FreHD protocol. MIT license included.

## General MIDI preservation

SC55PLAY preserves the original channel voice message stream without instrument or percussion remapping. All 128 programs on all 16 channels, both bank-select bytes, controllers, notes, pressure and pitch bend passed eight additional assembled-CMD mock tests in all four modes with and without explicit GM System On. See [GMMIDI](../gmmidi/README.md) for the dedicated executable and limitations. No SC55PLAY executable change required.
