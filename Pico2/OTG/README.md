# PICOOTGTEST v0.1 — experimental independent USB MIDI host

Separate from PICODIN and historical TinyUSB firmware. Uses the native RP2350 controller and existing OTG/LEKATO hardware. No TinyUSB linkage. Based on the polled register driver from [usbmsc](https://github.com/evaderkrub/usbmsc/tree/13ad9c4671186c3cc94f2ac5fa1ae935324d3607), copyright 2026 Dave Robins, MIT (see firmware/LICENSE-usbmsc). Adapted control and single-buffer bulk transfers; no mass-storage or hub functionality copied into the application. Hardware register layer retains upstream comments, including references to TinyUSB as documentation, not a dependency.

## Windows 11
```powershell
cd D:\Downloads\TRS-80-Model-III-Simple-Midi-Out
git pull --ff-only origin main
cd .\Pico2\OTG\firmware
.\Build-PicoOTG.ps1 -Clean
```
Output build/PICOOTGTEST.uf2. Uses Pico SDK 2.3.0 and installed official tools. No baud switch: standalone, no TRS-80 communication. UART0 115200 8N1. FT232 RXD to GP0 pin 1, GND pin 3, 3.3 V logic, no power/TXD.

Disconnect external VBUS power and OTG before connecting PC USB for BOOTSEL. Copy UF2, unplug PC, reconnect OTG and LEKATO, restore regulated 5 V. No other hardware changes. Start terminal before power-up. LED blinks waiting for full speed; solid after configuration. Prints raw device/config descriptors, VID/PID, endpoint addresses, packet sizes, cable counts, each transfer result, toggle and byte count. After 500 ms, sends CC120, piano program, ascending and descending C scale. On completion or failure, unplug/replug adapter to repeat. If notes stick after a failure use synth panic/reset; no automatic retransmission of ambiguous note events.

Supports one directly attached full-speed USB MIDI 1.0 interface at alternate setting zero with class-specific bulk OUT jack descriptor. No hub, USB MIDI 2.0, nonstandard endpoints, MIDI input polling or RS232/SMF integration yet. Bulk IN endpoint is reported only. Transfer success is not evidence of DIN delivery. No firmware cross-build or hardware verification yet. Same USB controller could still exhibit the same underlying fault.

Host parser tests: from firmware, compile `cc -std=c11 -Wall -Wextra midi_desc.c test_midi_desc.c -o test_midi_desc` and run. Tests are supplied but not executed in this commit.
