# One-way raw MIDI bridge with flow control

NodeMCU-32S, MAX3232CPE, BC547. Arduino IDE board NodeMCU-32S. No external MIDI library.
Upload GMIDI_ESP32_FLOW/GMIDI_ESP32_FLOW.ino. Host sends raw MIDI bytes at 9600 8N1; ESP32 retransmits at 31250 8N1 inverted on GPIO25. This is NOT the native file upload protocol and cannot be used with ESP32MID.CMD. The TRS-80 must parse MIDI files and schedule notes if file playback is desired.

| TRS-80 DB25 | MAX3232 | ESP32 |
|---|---|---|
| 2 TXD | 13 R1IN / 12 R1OUT | GPIO34 |
| 5 CTS | 7 T2OUT / 10 T2IN | GPIO26 |
| 7 GND | 15 GND | GND |

GPIO26 LOW permits transmission; HIGH pauses. Optional 10k pull-up to 3.3V on GPIO26 during reset. GPIO17 and GPIO35 need no external connection. Retain the existing MAX3232 charge pump and BC547 MIDI circuit.

Host must poll EA bit 6 (TX ready) and E8 bit 7 (CTS, verify polarity) before every byte. Open USB Serial Monitor at 115200: P pauses host, R resumes; buffered data still drains. At 9600 baud the output is faster than input, so manual pause is useful to test CTS. Resume before BREAK cleanup. This source is not yet compiled or bench validated. No native SMF parser or acknowledgements in this bridge.
