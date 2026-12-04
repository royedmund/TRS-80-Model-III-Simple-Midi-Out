# Unified Pico 2 MIDI coprocessor — development specification

> **Development freeze:** Universal Pico 2 v0.5 development has moved to [Orchestra MIDI](https://github.com/royedmund/TRS-80-Model-III-Orchestra-Midi/blob/main/FIRMWARE-DEVELOPMENT.md). This repository retains the pre-alpha v0.4 source and existing file-player clients until Orchestra is stable and all compatibility checks pass. The known-working hardware checkpoint remains v0.2.1; v0.4 is experimental. No firmware promotion yet.

## Goal

One operational RP2350 USB OTG firmware (PICOOTGV.uf2) for every TRS-80 Model III application: dedicated high-throughput SMF playback, responsive gaming audio, and bidirectional Orchestra composition/playback. Retain diagnostic and historical builds for recovery/testing, not separate application firmware. No Nano or alternative hardware backend. Current physical baseline v0.2.1 and current source v0.4 remain unchanged by this specification.

## Modes and compatibility

| Mode | Purpose | Host interface |
|---|---|---|
| File | MIDIPLAY/MIDITRAK: upload once, play independently using SMF tempo map | Existing A5/42/50/3F/18, optional visual telemetry 56/57 |
| Live | Games: immediate channel messages with optional short scheduled effects | Existing 58/F4 live session; FE is a private keepalive |
| Sequencer | Orchestra: timestamped score events, keyboard input, recording, optional MIDI clock | New versioned, negotiated packet mode, not yet implemented |

One active host session at a time; USB MIDI IN and OUT can run concurrently within a negotiated session. Preserve all existing legacy wire behavior, including no unsolicited UART replies. New clients can query capabilities while idle using an explicitly reserved command (opcode to be assigned after collision audit); fail safely on older firmware. Do not repurpose standard MIDI bytes inside live mode. Leave legacy MIDIPLAY.CMD and MIDITRAK.CMD unchanged until a tested improvement warrants revision. Keep 8.3 filenames and current FreHD workflow.

## Common timing and resource model

- RP2350 monotonic microsecond time is authoritative for scheduling. UART arrival is not a musical timestamp. Retain rational tempo conversion from SMF PPQN; queue absolute or delta musical time for native scores. Preserve event order at equal timestamps and never silently drop note-offs.
- For games, prioritize immediate events and cancellations over optional scheduled background effects; use bounded queues, short lookahead and voice/channel ownership. Optional GM background music mixed with sound effects needs explicit channel ownership, not concurrent legacy sessions.
- For Orchestra, compile known native score records into a buffered, timestamped event stream; start only after initial prebuffer and acknowledge queue credits. Treat rests as scheduled gaps, not busy-wait loops. Allow simultaneous keyboard monitoring and recording. Separate incoming event arrival timestamps from musical clock and playback position.
- Use fixed-capacity buffers with explicit memory budget (256 KiB file arena retained initially; bounded input/output queues, counters, and no dynamic allocation in the timing path).
- Keep 19200 8N1 as the standard, 9600 compatibility. At 19200 the wire limit is 1920 bytes/s each direction before framing. Existing 128-byte blocks with 3-byte overhead and one ACK have theoretical payload ceiling about 1876 bytes/s ignoring turnaround and host costs. Known hardware checkpoint about 1569 bytes/s. Optimize host CRC, FreHD reads, ACK turnaround and optional negotiated larger blocks only after measuring bottlenecks; do not confuse upload speed with note jitter.
- USB/DIN output remains paced to the actual adapter and synthesizer capacity. USB full-speed alone does not remove DIN's 31250 baud limit. Keep cable 0 initially.

## Proposed v0.5+ development phases (not released)

1. Shared scheduler instrumentation: record scheduled vs actual USB dispatch time, max/percentile lateness, queue high-water mark, overrun and underrun counts. Avoid unnecessary blocking waits and diagnostic logging in the hot path. Compare against baseline with identical files and settings.
2. MIDI Clock and transport: opt-in clock master from the SMF/score tempo map, F8 at 24 PPQN using a rational accumulator, FA/FB/FC and F2 as appropriate. Correct behavior through tempo changes, long rests and stop; no mandatory clock for ordinary GM modules. Optional external clock follower only after robust input. FE private keepalive is not forwarded as MIDI Active Sensing. GM1 program/voice rules do not imply MIDI clock support in every device.
3. USB MIDI IN: separate endpoint data toggles, bounded poll service, normal no-data/NAK must not trigger disconnect or block scheduled OUT. Distinguish timeout/NAK and genuine faults in host controller. Validate CIN, cable and message length; timestamp complete packets on receipt; queue channel messages, clock/transport and selected system events. Expose overflow diagnostics. No unrequested MIDI echo; optional explicit MIDI thru.
4. Versioned sequencer protocol: framed length, command/type, sequence number, payload and CRC16; bounded max frame, explicit ACK/NAK, duplicate suppression, credits and error recovery. Host-poll input batches and status to avoid flooding the Model III receive UART (no hardware flow control in current wiring). Define exact opcodes and lengths with tests before publishing. Commands: capability, open/close, tempo, queue events, arm/start, stop, position, input read, buffer status, panic. ACK means accepted by Pico, not played by external synth. Lost ACK must not cause duplicate musical events. Negotiate input support independently of output. Avoid interpreting arbitrary MIDI data as transport control.
5. Orchestra client: use negotiated mode with timestamps and credits, native note input and recording first; MIDI-to-native score conversion separately with explicit quantization, voice-count and articulation policy. Keep native live mode fallback and PC ORC-to-SMF path. Games retain immediate live path; add scheduled effects only if useful.
6. Update MIDIPLAY/MIDITRAK only where benchmarks justify it (larger negotiated blocks, position telemetry, optional clock controls); existing clients must continue to work with new firmware. File playback remains locally scheduled on Pico, not streamed in real time over RS-232.

## Acceptance and tests

- Existing known-working v0.2.1 UF2 backed up; test with separate development UF2 and preserve ability to roll back. No claim that v0.4 or future releases are hardware-verified until actual measurements.
- Host tests: exact rational clock/tempo changes; same-tick ordering; input parsing, no-data polling, malformed frames, CRC retry and duplicate prevention; buffer boundaries; cancel, session timeout and disconnect with note cleanup. Cross-build with Pico SDK and run on actual RP2350.
- Hardware tests with Model III/FreHD/MAX3232/LEKATO/GM receiver: repeated cold starts; complete identical SMF playback; compare upload B/s, late event count and measured jitter; game rapid SFX under load; play and record chords while score plays; input queue overflow and recovery; unplug/replug; BREAK/CLEAR; run each client sequentially without reflashing.
- Measure end-to-end game latency with a logic analyzer/MIDI capture (not just CPU timestamps), including USB adapter and DIN serialization. Initial engineering goals, not guarantees: sustain at least known upload baseline, no dropped notes under supported load, low-single-digit-ms added scheduling jitter for sparse events, and no legacy regression. Report dense chord serialization and USB NAK latency separately.
- GM reset only at appropriate session start; protect MIDI channel 10 percussion, note-off, sustain release and panic. A USB ACK is not confirmation of audible output. On disconnect a receiver may need local panic.

## References

- [Shared interface contract](INTERFACE.md)
- [Current hardware checkpoint](Pico2/OTG/WORKING-BASELINE.md)
- [Orchestra project](https://github.com/royedmund/TRS-80-Model-III-Orchestra-Midi)
- [Star Siege](https://github.com/royedmund/TRS-80-Model-III-MIDI-Invaders)
- [MIDI Association](https://midi.org/)
