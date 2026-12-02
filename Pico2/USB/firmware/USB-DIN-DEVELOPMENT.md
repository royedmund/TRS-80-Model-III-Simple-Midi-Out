# Independent DIN and USB development paths

The existing USB application logic remains the v0.4.2 baseline. The experimental DIN target shares the upload protocol, SMF parser and scheduler; it does not link TinyUSB host or require LEKATO. No change to PICOUSB.CMD. DIN is output-only for now.

## Windows builds

From Pico2/USB/firmware:

~~~powershell
.\Build-PicoNative.ps1 -Output USB -Baud 19200
.\Build-PicoNative.ps1 -Output DIN -Baud 19200 -Clean
~~~

Outputs: build-19200/PICONATIVE.uf2 and build-din-19200/PICODIN.uf2.
Both support 9600 as well. Use separate UF2s, not simultaneous output.
For USB A/B tests, retain the original TinyUSB checkout; clone a separate
release or commit into a different directory (verify compatibility and existence of tag before cloning).

~~~powershell
$Alt="$env:USERPROFILE\.pico-sdk\tinyusb-midi-alt"
git clone --branch 0.21.0 --depth 1 https://github.com/hathach/tinyusb.git $Alt
.\Build-PicoNative.ps1 -Output USB -Baud 19200 -TinyUsbPath $Alt -Clean
~~~

The alternative build directory includes the TinyUSB commit short hash. The alternative stack is not yet compiled or tested. Keep the SDK unchanged during comparisons. Use the original v0.4.2 FT232 logs before changing the library.

## DIN prototype

GP10 (physical pin 14) is a proposed dedicated PIO TX pin, idle high, 31250 baud 8N1.
GP4/GP5 remain RS232, GP0 debug. GP10 must feed a compliant 3.3 V MIDI OUT current-loop interface, not directly connect to a DIN jack. Use a verified 3.3 V MIDI OUT module (e.g. MIDI FeatherWing) and its documented TX, supply and ground connections. No MIDI IN circuitry yet. Do not connect 5 V logic to GP10. Disconnect LEKATO for DIN test. External regulated power via the existing safe power arrangement or PC USB alone, not both on VBUS.

First scope GP10 without a synthesizer attached: idle high, 32 us bit duration, 320 us per byte, startup scale beginning about 500 ms after init. Then connect compliant MIDI OUT to synth MIDI IN. Wait six seconds and run PICOUSB.CMD (F=19200/D=9600). Debug UART0 115200 8N1. DIN counters track bytes submitted to PIO, not physical delivery. Bounded 63-byte software queue plus hardware FIFO; enqueue each MIDI packet atomically, retry on congestion. Timing may be late for dense events, no running-status output compression yet.

References: https://github.com/rppicomidi/pico-usb-midi-interface (PIO serial MIDI architecture), https://github.com/raspberrypi/pico-examples (PIO UART examples), https://github.com/rppicomidi/usb_midi_host (host reference), https://github.com/rppicomidi/pico_usb_host_troubleshooting. No external source copied into this implementation. The new PIO target and script have not yet been built on Windows or tested on hardware. USB fault remains unresolved.
