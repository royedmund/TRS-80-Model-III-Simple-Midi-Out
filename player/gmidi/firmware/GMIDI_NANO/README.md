# GMIDI Nano firmware v0.4

Same classic Nano ATmega328P 5V/16MHz, MAX3232 logic RX on D10, D1 MIDI OUT at 31250. Install NeoSWSerial by SlashDevin via Arduino IDE Library Manager. Compile and upload the matching firmware before using GMIDI v0.3. Disconnect MIDI IN on synth during upload. Default HOST_BAUD=9600UL, CLOCK_LEAD_US=80000UL, USE_NEOSWSERIAL=1, CLEAR_WATCHDOG_REBOOT=0. For 19200 change HOST_BAUD and select GMIDI 8/9 only. Standard SoftwareSerial fallback USE_NEOSWSERIAL=0.

CLEAR uses private FE token, never forwarded. Ends partial SysEx, stops clock if armed, sends CC64/120/123 on all channels then F0 7E 7F 09 01 F7, flushes UART, delays 100ms, clears playback state and RX queue. This is a logical reset by default, not a hardware reboot.

For true watchdog reboot only after confirming a modern Optiboot bootloader, set CLEAR_WATCHDOG_REBOOT=1. Do not enable on ATmega328P (Old Bootloader); older bootloaders can enter a watchdog reset loop. See https://support.arduino.cc/hc/en-us/articles/5779192727068-Reset-your-board. No hardware changes. No ACK or autobaud. Host waits 5–6s before presenting files. Actual AVR compilation and physical reset/reboot have not yet been tested. Desktop mocks only. GM reset may be ignored by non-GM synthesizers. Normal EOF and BREAK do not send GM System On.

Older firmware remains in ../../../gmmidi/firmware/GMMIDI_NANO (see repository tree).
