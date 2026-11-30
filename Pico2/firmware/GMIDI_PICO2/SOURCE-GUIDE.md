# Firmware source guide

Native PICOFILE is the primary target. Legacy burst firmware is independently built; it does not add code to the native executable.

| File | Responsibility |
|---|---|
| native.cpp | UART0 IRQ, ring and GP3 flow control, responses, scheduler, cleanup |
| upload.hpp | CRC16, stop-and-wait ACK/NAK, 256 KiB arena |
| smf.hpp | SMF bounds, 64-track stable merge, running status and rational tempo clock |
| test_native.cpp | Host-side parser, upload and timing tests |
| main.cpp / engine.hpp / flow.hpp | Legacy burst adapter, scheduler and hysteresis |
| test_engine.cpp | Burst tests |
| CMakeLists.txt | Four independent RP2350 Arm targets |
| build-windows.ps1 | Native Windows build wrapper |
| build-linux.sh | Ubuntu / Debian / WSL2 build wrapper |

UART0 GP1 RX/GP0 TX, GP3 software RTS via MAX3232; low means ready. GP2 reserved. UART1 GP4 MIDI TX 31250. IRQ and masked foreground share 4096-byte RX ring; foreground owns parser state. Pause at 3072, resume at 1024. Each 128-byte block is CRC checked before ACK. Entire SMF validated before playback. Track merge uses minimum absolute tick; tie order is track index. Tempo metadata updates exact rational time, generated MIDI Clock uses 1/24 SMF tick units. TX checked per byte. GM reset guard shifts later deadlines 50 ms. Three-second heartbeat watchdog, bounded stop/EOF cleanup. No heap, Arduino, deep MIDI FIFO or multicore synchronization. Dense notes still serialize at DIN rate; cleanup can cut tails.

[Protocol and operation](../../PICOFILE.md) · [Wiring](../../../../hardware/pico2-bidirectional.md) · [Windows 11](WINDOWS11.md) · [Ubuntu / Debian](LINUX.md). Inline comments document existing behaviour; no firmware protocol changes for PICOFILE v2.1.
