# Pico 2 USB MIDI players

Active Model III / LDOS 5.3.1 raw MIDI transport, no RTS/CTS. Match the PICOSERIAL v0.3 UF2 baud. GP4 TX, GP5 RX. USB MIDI cable 0.

- PICOTEST: 6 selects 9600, 9 selects 19200. Repeating C major scale and triad with piano, organ, strings and choir patches. BREAK sends channel 1 panic and exits. Requires LDOS timer at 4288h.
- PICOUSB: FreHD SMF player derived from the historical raw MIDI MIDIPLAY v2.0. Select file; 6/7 = 9600 at 25/30 Hz; 8/9 = 19200 at 25/30 Hz. F/G/H select file/GM1/GM2 initialization. CLEAR returns to list; BREAK exits. Format 0 and limited format 1 conversion (16 tracks, 16-bit file offsets). Not compatible with legacy framed Pico or Nano firmware.

Build on Windows with Python 3:
```powershell
python build.py PICOTEST
python build.py PICOUSB
```
Import binary CMD files via FreHD IMPORT2. Source derived from historical raw transport; new binaries and physical serial playback require verification. No flow control: dense traffic or disconnected USB can lose data.
