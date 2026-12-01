#pragma once
// NodeMCU ESP-32S V1.1 (38-pin ESP-WROOM-32), MAX3232CPE and BC547.
#ifndef HOST_BAUD
#define HOST_BAUD 9600
#endif
#define HOST_RX 34
#define HOST_TX 17
#define HOST_RTS 26
#define HOST_CTS 35
#define MIDI_TX 25
static_assert(HOST_RX != HOST_CTS && HOST_TX != HOST_RTS && MIDI_TX != HOST_TX && MIDI_TX != HOST_RTS, "UART pin conflict");
