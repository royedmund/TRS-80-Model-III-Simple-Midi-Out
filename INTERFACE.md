# Shared MIDI interface — Model III

The only supported hardware for project development is the [Pico 2 native USB OTG interface](Pico2/OTG/README.md): Model III RS-232, bidirectional MAX3232 at 3.3 V, Pico UART1 GP4/GP5, USB MIDI 1.0 adapter, sound module. Default 19200 8N1 (9600 build also available). Use a matching firmware baud. Preserve the hardware-tested UF2.

## File playback
MIDIPLAY and MIDITRAK use the existing SMF upload protocol (A5, length, CRC16, 128-byte blocks, 50 play, 3F status, 18 cancel). No changes to their CMD files. MIDITRAK optionally uses 56/57 telemetry.

## Live audio (v0.4 experimental)
For games, native score players and other applications:
- With file playback idle and Pico ready, send one byte 58h to enter live mode. No response is sent. Do not send 58h as an in-session command; it is ordinary MIDI data in this mode.
- Stream channel voice bytes, including running status. Complete universal GM1/GM2 System On messages are supported. Other SysEx and system messages are ignored. No automatic GM reset in live mode.
- Send F4h to close the live session after application note-offs. This private byte is intercepted even mid-message; normal cleanup follows. Allow cleanup/ready LED before opening a file player. FEh is an optional keepalive and not forwarded. Ten seconds without input closes the session and releases notes. Do not run two clients simultaneously.
- Live mode is one-way and does not acknowledge delivery; no cable detection at the TRS-80. Keep message density within the paced USB MIDI output capacity. A USB fault may require reconnect and synth panic.
- After a client crashes, wait at least ten seconds without serial traffic, or reset the Pico before launching another client.

Build `Build-PicoOTG.ps1 -Target Visual -Baud 19200 -Clean` for file playback, visualisation and live MIDI in one UF2. Player target also includes live mode but omits visual telemetry. Test target is standalone only. Experimental source, not yet cross-compiled or hardware tested. v0.2.1 is the known-working file-playback checkpoint, not live compatible.
