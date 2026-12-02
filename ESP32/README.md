# Current ESP32 development: raw MIDI without flow control

See [RawMIDI v2.0](RawMIDI/README.md) for the new experimental no-handshake firmware and FreHD MIDIPLAY.CMD. The earlier CTS and native-file versions below are retained for reference, not required for this configuration.

# ESP32MID v0.3 — NodeMCU ESP-32S V1.1

Experimental wired native-file prototype for the TRS-80 Model III. Target: 38-pin NodeMCU ESP-32S V1.1 (ESP-WROOM-32), external Maxim MAX3232CPE at 3.3 V, BC547 5 V MIDI current-loop driver.

## Build and upload

Arduino IDE: install Espressif ESP32 core 3.0.7 and MIDI Library by FortySevenEffects 5.0.2. Select **NodeMCU-32S**, open GMIDI_ESP32/GMIDI_ESP32.ino and upload over Micro-USB. CLI FQBN: esp32:esp32:nodemcu-32s. Default HOST_BAUD 9600; optional 19200 build must match the host. UART0 remains available for USB programming/debugging. UART1 handles RS-232; UART2 handles inverted 31250 8N1 MIDI TX. No Wi-Fi/Bluetooth or software UART.

## Hardware

See [complete wiring and bench checks](hardware/wiring.md) and [BOM](hardware/bom.csv).

| NodeMCU | Function | MAX3232 pin |
|---|---|---|
| GPIO17 | UART1 TX | 11 |
| GPIO34 | UART1 RX | 12 |
| GPIO26 | Active-low RTS (software-controlled) | 10 |
| GPIO35 | Active-low CTS (hardware TX gating) | 9 |
| GPIO25 | Inverted UART2 MIDI TX | BC547 via 4.7k |
| 3V3 | Supply | 16 |
| GND | Common ground | 15 |

RTS is deliberately managed by the application to pause during validation and RX buffer pressure; CTS is peripheral hardware flow control. Both control wires must be connected, and the host must assert RTS to receive replies. GPIO34/35 are input-only and have no internal pull resistors.

## Host and protocol

Build host: python3 build.py ESP32MID in this directory. Import ESP32MID.CMD into LDOS in binary mode. The existing A6 handshake, CRC-16 upload, status replies and heartbeat are unchanged; CRC errors abort upload (no automatic retry). Native SMF format 0/1, PPQN, up to 64 tracks, selected SysEx and tempo handling. Arena up to 256 KiB subject to available heap (minimum 32 KiB, 32 KiB internal headroom). Complete file upload precedes playback. CLEAR returns to file selection; BREAK exits. Running status and 320 us byte pacing retained. MIDI library handles cleanup messages without changing UART settings.

## Status

Source updated for the NodeMCU/BC547 prototype; compilation and physical validation pending. Check CI results before using binaries. Test CTS/RTS with the actual Model III and cable before connecting the synth.

References: [NodeMCU pinout (Otto Winter 2018)](https://www.sudo.is/docs/esphome/boards/esp32nodemcu/), [Geekworm NodeMCU-32S](https://wiki.geekworm.com/NodeMCU-32S), [Maxim 16-pin typical operating circuit](https://www.alldatasheet.jp/html-pdf/73152/MAXIM/MAX3232CPE/1603/12/MAX3232CPE.html).

## One-way raw MIDI diagnostic bridge

See [RawFlow](RawFlow/README.md) for a separate CTS-controlled raw MIDI firmware. The existing native-file firmware remains unchanged.
