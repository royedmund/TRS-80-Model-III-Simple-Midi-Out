#pragma once
#include <MIDI.h>
// Output-only transport: preserve the UART configuration owned by firmware.
struct WiredSettings : midi::DefaultSettings {
 static const unsigned SysExMaxSize=8;
 static const bool UseRunningStatus=false;
};
class WiredTransport {
 HardwareSerial& port;
public:
 static const bool thruActivated=false;
 explicit WiredTransport(HardwareSerial& p):port(p){}
 void begin(){}
 bool beginTransmission(midi::MidiType){return true;}
 void endTransmission(){}
 void write(uint8_t b){port.write(b);}
 unsigned available(){return 0;}
 uint8_t read(){return 0;}
};
