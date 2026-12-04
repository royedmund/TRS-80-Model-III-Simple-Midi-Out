# v0.5.0-alpha.1 — shared scheduler checkpoint

## Stage 1 changes

- One source for file playback and legacy live gaming/native score playback; Visual remains the common operational build.
- Replaced the blocking 1 ms software pacing sleep with a deadline gate. Still deliberately retains the conservative 1 ms gap after each completed USB packet. The existing HCD transaction itself can block up to its timeout; this is not yet a fully asynchronous USB driver.
- Live events now enter a 128-packet FIFO (about 2 KiB on the target, subject to compiler layout). Service one packet per loop; preserve FIFO order, including note-off and complete GM reset. F4 closes only after queued events have been dispatched; input after close is ignored until session ends. Wait for the ready LED and cleanup before launching another client. Overflow aborts with state 15 and attempts panic cleanup; no silent overwrites. Following an abnormal live stop, discard remaining raw input until F4 or ten seconds of serial silence (prevent accidental file commands from MIDI data). Interrupted live GM SysEx is terminated when USB is still usable.
- GM initialization is now two paced packets across scheduler passes. Interrupted initialization sends terminating F7 when possible. Keep the 100 ms receiver settling time.
- UART RX high-water mark, live queue high-water mark and overflow count. Timing histogram measures successful dispatch relative to scheduled SMF time or complete live-message receipt; it does not measure physical DIN arrival or audible output. Separate maximum successful USB transaction duration. Deferred periodic diagnostics while active, to avoid UART0 logging stalls.
- Legacy commands, CRC, ACK/NAK, watchdogs, 19200/9600 baud and both existing CMD files are unchanged. No new UART bytes or unsolicited replies. File playback remains single-track/merged SMF 0/1 as previously supported. The ready LED can briefly turn off during closing and cleanup.
- MIDI Clock, true MIDI IN, timestamped Orchestra sequencing and high-speed negotiated upload are not implemented in this checkpoint.

## Host tests

From firmware directory:

```sh
g++ -std=c++17 -Wall -Wextra -Werror -pedantic test_scheduler.cpp -o test_scheduler
./test_scheduler
```

Tests cover FIFO ordering, wraparound, full queue refusal, empty/pop, reset/peak, nonblocking pace boundary and histogram/p95. Host tests cover only the scheduler helper, not RP2350/HCD integration. Pico SDK cross-build and hardware testing still required.

## Hardware measurement procedure

1. Back up the currently working UF2. Build Visual with 19200 baud and flash the experimental UF2 only when ready to test.
2. With the same FreHD MIDI file and LEKATO/GM receiver, record upload duration, audible completion, UART faults, and stop summary. Repeat on the old baseline.
3. Test a game and Orchestra's existing live playback; verify same-tick notes, long rests, BREAK/CLEAR, normal close, consecutive sessions and rapid sound effects.
4. Capture UART0 at 115200. STOP summary fields: samples, late10ms (strictly >10 ms), maxUs, p95UpperUs (histogram upper bound; UINT64_MAX means >10 ms), usbMaxUs (successful transactions), rxPeak, livePeak, liveOverflow, bins (<=1, <=2, <=5, <=10, >10 ms). File and live metrics measure different deadlines; do not compare directly. File samples count channel voice messages, not metadata or SysEx; live samples count dispatched USB packets including supported SysEx. Logs may be deferred until idle/cleanup; start another session only after the previous summary/ready state.
5. Record actual end-to-end note timing with a logic analyser/MIDI capture. No speed or latency improvement is claimed until measured. USB transfer failures may require reconnect and receiver panic.

## Next stage

Optional MIDI Clock from rational PPQN tempo map, then safe bounded USB IN polling. Preserve all existing clients.
