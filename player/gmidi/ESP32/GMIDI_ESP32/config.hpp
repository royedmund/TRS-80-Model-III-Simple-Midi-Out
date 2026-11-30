#pragma once
// EXAMPLE ONLY: original ESP32-WROOM, not verified against your RS232 PCB.
// GPIO16/17 may be unavailable on PSRAM boards. Change to actual routing.
#ifndef HOST_BAUD
#define HOST_BAUD 9600
#endif
#define HOST_RX 16
#define HOST_TX 17
#define HOST_RTS 25
#define MIDI_TX 26
