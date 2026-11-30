# ESP32MID v0.2 — independent wired native-file prototype
Build host: `python3 build.py ESP32MID` in this directory. Import generated ESP32MID.CMD into LDOS in binary mode. Separate A6 handshake prevents accidentally selecting the Pico bridge. All other CRC/block/status semantics inherited from native protocol. No dependency on Pico source files or binaries.
Arduino IDE: install ESP32 core 3.x and MIDI Library by FortySevenEffects 5.0.2; open GMIDI_ESP32/GMIDI_ESP32.ino. Original ESP32-WROOM example GPIOs in config.hpp are NOT verified for your board. File arena allocated after UART setup: up to 256 KiB in PSRAM when available; otherwise largest 16 KiB increment fitting internal memory with 32 KiB headroom, minimum 32 KiB. Oversize files are rejected by firmware. Host maximum remains 256 KiB. 9600 default, 19200 optional; match host baud. Software RTS on configured pin through MAX3232; not automatic hardware RTS. DIN output 31250 8N1.
Library encodes generated cleanup CC messages. Raw scheduled MIDI uses channel running status, a 320 us byte pacing guard and nonblocking UART availability checks. Library running status remains disabled for explicit cleanup messages. No USB MIDI, Wi-Fi or Bluetooth. No physical validation yet.
Wiring: DB25 2 TXD -> RS232 receiver -> HOST_RX; DB25 3 RXD <- RS232 driver <- HOST_TX; DB25 5 CTS <- RS232 driver <- HOST_RTS; DB25 7 common ground. Verify onboard routing. MIDI_TX -> 74HCT125 pin 2; pin 1 ground, 3 -> 220 ohms -> DIN 5; +5V -> 220 ohms -> DIN 4; 14 +5V, 7 ground, 100nF bypass. Unused enables 4,10,13 high and inputs 5,9,12 ground. DIN 2 shield/source ground. Use 10k pullup on RTS. No direct RS232 to GPIO. Verify idle current before synth connection.

## Available-parts alternative: 74HCT244

[74HCT244 wiring and schematic](../Shared/hardware/74hct244-midi-out.md). Use existing DIP-20 stock in place of the external 74HCT125/74AHCT125 where required. Preferred parts for new purchases remain the 125 devices. Retain the existing 220 ohm output resistors. No firmware changes; hardware validation pending.

## Complete 74HCT244 prototype circuit

![ESP32 RS232 RS232 MIDI schematic](hardware/rs232-midi-74hct244.svg)

[Full-size schematic](hardware/rs232-midi-74hct244.svg). Use the [shared DIP-20 pin table](../Shared/hardware/74hct244-midi-out.md). The original 125 design is retained and preferred for new purchases. * GPIO routing and onboard transceiver channels provisional. Add external MAX3232 if return/CTS channels are unavailable. No firmware changes.

## Build status

Host menu ENTER handling corrected; UART stale replies drained at setup. Native Format 0/1 merge, CRC-16 upload and heartbeat retained. CRC errors abort upload (no automatic retry). Arduino ESP32 HardwareSerial and esp_timer plus FortySevenEffects MIDI Library 5.0.2; no software UART or wireless. Firmware compilation and hardware tests pending; use successful CI artifact only.
