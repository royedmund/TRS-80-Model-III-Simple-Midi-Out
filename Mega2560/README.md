# Arduino Mega 2560 — GMIDI_MEGA2560 v0.2

Independent wired MIDI OUT prototype for TRS-80 Model III (LDOS/FreHD). Uses existing [NANOMIDI.CMD](../Nano/NANOMIDI.CMD) and its framed protocol; no changes to Nano/Pico/ESP32 firmware. Mega has 8 KiB SRAM and four hardware UARTs. The Mega is not a native SMF upload target: TRS-80 still parses/merges MIDI at 25/30 Hz. 4096-byte playback FIFO; dedicated USART1 RX ISR with 1024-byte ring, Arduino HardwareSerial UART2 TX. No NeoSWSerial, USB MIDI or wireless.

![Mega 2560 wiring](hardware/rs232-midi-74hct244.svg)

[Bill of materials](hardware/bom.csv) · [Buffer pin table](../Shared/hardware/74hct244-midi-out.md).

| DB25 | MAX3232 module | Mega 2560 |
|---|---|---|
| 2 TXD | R1IN → R1OUT | D19 RX1 |
| 5 CTS | T1OUT ← T1IN | D22 software RTS |
| 7 GND | GND | GND |
| — | VCC | 5 V (compatible module only) |

D18 TX1 reserved/unconnected, DB25 pins 3/4 unused. Tie unused T2IN low if not terminated. D22 10k to 5 V; LOW ready, HIGH pause. D16 TX2 (31250 baud) to 74HCT244 pin 2; 10k pullup to 5 V. Pin 18 → 220 ohm → DIN5; +5 V → 220 ohm → DIN4; DIN2 source ground; DIN1/3 NC. HCT244 pins 1,10 ground; 19,20 +5 V; unused inputs 4,6,8,11,13,15,17 ground; unused outputs NC. 100 nF between 20/10. Prefer 74HCT125 or AHCT125 for new parts, but use stocked HCT244. USB powers board, no second supply/backfeed. Serial0 reserved for programming; never apply RS232 voltage to GPIO.

## Build

Arduino IDE: install Arduino AVR Boards 1.8.6 and MIDI Library 5.0.2 by FortySevenEffects. Select Arduino Mega or Mega 2560, ATmega2560. Open firmware/GMIDI_MEGA2560/GMIDI_MEGA2560.ino with all headers in same directory. Default 9600, set HOST_BAUD to 19200 for fast mode. Dedicated USART1 interrupt receiver reserves 1023 usable bytes. ISR asserts D22 RTS at 768 bytes or on FE/DOR/UPE/ring overflow; resumes at <=256 with queue hysteresis. Foreground accesses 16-bit indices atomically. Playback queue pauses at 2048 bytes or 12 groups and resumes at <=1024 and <=6 groups (partial records may finish). Fault discards queued input and silences playback; explicit FE reset required. Do not use Arduino Serial1 in this sketch because it owns the same RX vector. No host ACK/CRC in this transport; cannot guarantee detection of all bit errors or retransmission. Library encodes cleanup CC messages; raw timed stream retains wire semantics.

```sh
arduino-cli core install arduino:avr@1.8.6
arduino-cli lib install "MIDI Library@5.0.2"
arduino-cli compile --fqbn arduino:avr:mega:cpu=atmega2560 --build-property 'compiler.cpp.extra_flags=-DHOST_BAUD=9600UL' --output-dir dist firmware/GMIDI_MEGA2560
```

Run from Mega2560 folder. Select NANOMIDI modes 6/7 (9600, 25/30 Hz) or 8/9 (19200, 25/30 Hz); P toggles CTS polarity; CLEAR returns to browser, BREAK exits. Start at 9600. Test idle voltage, CTS, clock, dense passages, EOF, cancel, cable loss and reset before connecting synth. CI compiles both baud profiles and packages existing CMD and HEX. v0.2 source and regression tests committed; AVR compile/link, SRAM report and physical throughput still require verification.

## Serial and MIDI library choices

Arduino AVR HardwareSerial is retained for MIDI TX; FortySevenEffects MIDI Library handles generated cleanup. Direct raw output preserves timed bytes and existing running status. The independent USART1 RX driver avoids silent core receive-buffer loss and asserts RTS from ISR. [avr-uart](https://github.com/andygock/avr-uart) is a reference for interrupt rings and error reporting; no third-party code copied. No software serial. DIN remains 31250 baud; host stays 9600/19200. The scheduler still uses the Model III 25/30 Hz framing and cannot create bandwidth beyond DIN.

## References

- [Arduino Mega 2560](https://docs.arduino.cc/hardware/mega-2560)
- [Reggi3/megamidi](https://github.com/Reggi3/megamidi) — Reference:  megamidi is a midi controller firmware for the arduino mega2560; license CC0-1.0. No code copied.
- [Arduino forum Mega MIDI controller discussion](https://forum.arduino.cc/t/midi-controller-with-mega-2560/1113101) — USB controller discussion, not used as firmware source.
- [FortySevenEffects MIDI Library](https://github.com/FortySevenEffects/arduino_midi_library)
- [TI SN74HCT244](https://www.ti.com/lit/ds/symlink/sn74hct244.pdf)
- Existing Nano firmware (MIT), adapted for dedicated hardware UARTs.
