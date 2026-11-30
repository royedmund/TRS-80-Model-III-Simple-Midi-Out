/* GMIDI Nano v0.8 — CTS-controlled framed transport only (MIT).
 * Classic 5V ATmega328P, 16MHz. D10 NeoSWSerial RX, D11 unused,
 * D1 hardware MIDI TX 31250, D4 active-low RTS via MAX3232 T1IN.
 * HOST_BAUD=9600/19200; NANOMIDI.CMD modes 6/7/8/9.
 * F6+25/30, F1 tempo, F2/F3 frames, FE reset, FC abort.
 * No raw/legacy protocol, no SoftwareSerial fallback or note bitmap.
 */
#include <Arduino.h>
#ifndef HOST_BAUD
#define HOST_BAUD 9600UL
#endif
#ifndef CLOCK_LEAD_US
#define CLOCK_LEAD_US 80000UL
#endif
static_assert(HOST_BAUD==9600UL||HOST_BAUD==19200UL,"Choose a supported Model III baud rate");
static_assert(CLOCK_LEAD_US>=40000UL&&CLOCK_LEAD_US<=160000UL,"Choose 40-160 ms");
#include <NeoSWSerial.h>
#include <util/atomic.h>
#include "flow.hpp"
#ifdef USE_MIDI_LIBRARY
#include "wired_midi.hpp"
static WiredTransport transport(Serial);
static midi::MidiInterface<WiredTransport,WiredSettings> midiOut(transport);
#endif
NeoSWSerial host(10,11);
// Single producer (RX ISR), single consumer (loop), 8-bit indices wrap
// naturally. One slot is reserved: 255 usable bytes, no malloc.
// Store bytes only; no parser, clock calculations or MIDI TX in callback.
static volatile uint8_t rx[256],rxHead=0,rxTail=0;
static volatile bool rxLost=false;
static void rxChar(uint8_t b){
 const uint8_t h=rxHead,next=uint8_t(h+1);
 if(next==rxTail){PORTD|=_BV(PD4);rxLost=true;return;}
 rx[h]=b;rxHead=next;
 // Interrupt-side high water protects the ring even during foreground work.
 if(uint8_t(next-rxTail)>=192)PORTD|=_BV(PD4);
}
static int rxRead(){
 const uint8_t t=rxTail;
 if(t==rxHead)return -1;
 const uint8_t b=rx[t];rxTail=uint8_t(t+1);return b;
}
static bool rxOverflow(){
 bool lost;
 ATOMIC_BLOCK(ATOMIC_RESTORESTATE){
  lost=rxLost;
  if(lost){rxLost=false;rxTail=rxHead;}
 }
 return lost;
}
static void rxBegin(){host.attachInterrupt(rxChar);host.begin(HOST_BAUD);}
constexpr uint16_t CAP=512, MASK=CAP-1;
uint8_t q[CAP];
uint16_t head=0,tail=0,count=0,groups=0;
uint32_t deadline=0,lastInput=0,period=40000;
uint8_t frac=0;
bool sx=false,terminateSx=false,waiting=false,panic=false;
enum State:uint8_t {IDLE,STREAM,DRAIN,FAULT}; State state=IDLE;
uint8_t panicCh=0,panicCC=0,panicByte=0;
static const uint8_t cleanupCC[]={120,64,66,67,123};
static bool due(uint32_t a,uint32_t b){return int32_t(a-b)>=0;}
// Clock phase is measured in units of 1/24 microsecond modulo the tempo.
// Each LDOS interval advances nominal time but is stretched to the actual
// scheduler deadline (including slew). No clock pulses during rebuffering.
static bool clockMode=false, clockArmed=false, clockRunning=false, clockStop=false;
static uint8_t tempoBytes=0;
// Framed wire decoder: a group is not eligible for playback until every
// advertised data byte is received. FIFO retains the existing compact
// internal token representation; wire tags never reach the DIN output.
static bool startPending=false, lengthPending=false, finalFrame=false;
static uint8_t frameRemaining=0;
static void resetDecoder(){startPending=lengthPending=finalFrame=false;frameRemaining=0;tempoBytes=0;}
static uint32_t clockTempo=500000, clockPhase=0, pulseNumerator=0;
static uint8_t highWater=5;
static uint32_t intervalStart=0, intervalLength=0, intervalNominal=0, pulseAt=0;
static void cancelClock(){
 if(clockArmed)clockStop=true;
 clockMode=clockArmed=clockRunning=false;intervalNominal=0;
}
static void setTempo(uint32_t t){
 // Outside a practical 10–600 BPM range, disable clock only, keep music.
 if(t<100000UL||t>6000000UL){cancelClock();return;}
 // Repeated tempo events do not need expensive AVR 64-bit division.
 if(t==clockTempo)return;
 clockPhase=uint32_t(uint64_t(clockPhase)*t/clockTempo);
 clockTempo=t;
}
static void schedulePulse(){
 // 24-unit phase -> microseconds, then map onto actual slewed interval.
 uint32_t u=(pulseNumerator+23)/24;
 pulseAt=intervalStart+(u*intervalLength+intervalNominal-1)/intervalNominal;
}
static void clockInterval(uint32_t begin,uint32_t end,uint32_t nominal){
 if(!clockRunning)return;
 intervalStart=begin;intervalLength=end-begin;intervalNominal=nominal;
 pulseNumerator=clockTempo-clockPhase;
 // At 10-600 BPM this loop executes at most ten times. Avoid AVR division.
 clockPhase+=nominal*24UL;
 while(clockPhase>=clockTempo)clockPhase-=clockTempo;
 if(pulseNumerator<=nominal*24UL)schedulePulse();
}
static bool serviceClock(uint32_t now){
 if(clockStop){Serial.write(0xfc);clockStop=false;return true;}
 if(!clockRunning||!intervalNominal||pulseNumerator>intervalNominal*24UL)return false;
 if(!due(now,pulseAt))return false;
 Serial.write(0xf8);pulseNumerator+=clockTempo;
 if(pulseNumerator<=intervalNominal*24UL)schedulePulse();
 return true;
}
static void clearQueue(){head=tail=count=groups=0;waiting=false;}
static void requestPanic(){resetDecoder();cancelClock();clearQueue();terminateSx|=sx;panic=true;panicCh=panicCC=panicByte=0;}
static void fail(){requestPanic();state=FAULT;}
static void start(uint8_t rate,uint32_t now){
 if(state!=IDLE||count||sx||panic)requestPanic();else clearQueue();
 resetDecoder();clockMode=true;clockArmed=clockRunning=false;
 clockPhase=0;clockTempo=500000;intervalNominal=0;
 period=rate==25?40000UL:33333UL;frac=0;
 highWater=uint8_t((CLOCK_LEAD_US+period-1)/period+1);
 deadline=now+CLOCK_LEAD_US;lastInput=now;state=STREAM;
}
static void put(uint8_t b){if(count==CAP){fail();return;}q[head]=b;head=(head+1)&MASK;++count;}
static void commitFrame(){
 put(finalFrame?0xfa:0xf8);if(state==FAULT)return;
 ++groups;if(finalFrame)state=DRAIN;
}
static bool resetRequested=false;
// Reserve enough space for a maximum 127-byte frame and its marker.
// Stop decoding at a record boundary, not just incoming UART traffic.
static bool decoderBackpressure(){
 return state==STREAM && !startPending && !lengthPending && !frameRemaining && !tempoBytes && groups && count>=256;
}
static void receive(uint8_t b,uint32_t now){
 // FE resets the private transport without changing receiver mapping.
 if(b==0xfe){resetRequested=true;return;}
 // Explicit abort works even in the middle of a record. Reserved F6
 // cannot occur in supported MIDI payloads or tempo/length fields.
 if(b==0xfc){requestPanic();state=IDLE;return;}
 if(b==0xf6){if(state!=IDLE||startPending){fail();return;}startPending=true;lastInput=now;return;}
 if(startPending){
  startPending=false;if(b!=25&&b!=30){fail();return;}
  start(b,now);return;
 }
 if(state==STREAM){
  lastInput=now;
  if(tempoBytes){if(b>15){fail();return;}put(b);if(state!=FAULT)--tempoBytes;return;}
  if(lengthPending){
   lengthPending=false;if(b>127){fail();return;}
   frameRemaining=b;if(!b)commitFrame();return;
  }
  if(frameRemaining){
   if(b>=0xf1&&b!=0xf7){fail();return;}
   put(b);if(state!=FAULT&&!--frameRemaining)commitFrame();return;
  }
  if(b==0xf1){tempoBytes=6;put(b);return;}
  if(b==0xf2||b==0xf3){finalFrame=b==0xf3;lengthPending=true;return;}
  fail();return;
 }
}
static void sendMusic(uint8_t b){
 Serial.write(b);
 if(b==0xf0)sx=true;else if(b>=0x80&&b<0xf8)sx=false;
}
static void servicePanic(){
 if(terminateSx){Serial.write(0xf7);sx=terminateSx=false;return;}
 if(panicCh==16){panic=false;return;}
 // All Sound Off, pedal release, All Notes Off on all 16 channels.
 // No per-note bitmap needed; preserves GM program and bank state.
 if(panicByte==0)Serial.write(uint8_t(0xb0|panicCh));
 else if(panicByte==1)Serial.write(cleanupCC[panicCC]);
 else Serial.write(uint8_t(0));
 if(++panicByte==3){panicByte=0;if(++panicCC==5){panicCC=0;++panicCh;}}
}
static void service(uint32_t now){
 if(Serial.availableForWrite()<56)return;
 if(serviceClock(now))return;
 if(panic||terminateSx){servicePanic();return;}
 if(state==FAULT||state==IDLE)return;
 {
  if(clockMode&&!clockArmed&&groups&&due(now,deadline-2000UL)){
   if(due(now,deadline-1000UL))deadline=now+2000UL;
   clockArmed=true;waiting=false;Serial.write(0xfa);return;
  }
  if(!due(now,deadline))return;
  if(!groups){waiting=true;return;}
  if(waiting){deadline=now;waiting=false;}
  if(clockMode&&!clockRunning){clockRunning=true;Serial.write(0xf8);return;}
 }
 if(!count)return;
 uint8_t b=q[tail];tail=(tail+1)&MASK;--count;
 if(b==0xf1){
  if(count<6){fail();return;}
  uint32_t t=0;for(uint8_t i=0;i<6;++i){uint8_t n=q[tail];tail=(tail+1)&MASK;--count;if(n>15){fail();return;}t=(t<<4)|n;}
  if(clockMode)setTempo(t);return;
 }
 if(b==0xf8){
  --groups;uint32_t begin=deadline, nominal=period;
  if(period==33333UL&&++frac==3){++nominal;frac=0;}
  deadline+=nominal;
  if(groups>highWater)deadline-=200;else if(groups<2)deadline+=200;
  clockInterval(begin,deadline,nominal);return;
 }
 if(b==0xfa){--groups;requestPanic();state=IDLE;return;}sendMusic(b);
}
// CLEAR is intentionally blocking only during reset, never during music.
// No bytes from the abandoned song may be forwarded after this point.
static void resetTransport(){
 const bool stop=clockArmed||clockRunning||clockStop;
 const bool endSx=sx||terminateSx;
 requestPanic();
 Serial.flush(); // drain any bytes already in the hardware UART
 if(endSx)Serial.write(0xf7);
 if(stop)Serial.write(0xfc);
 for(uint8_t ch=0;ch<16;++ch)for(uint8_t cc:cleanupCC){
  #ifdef USE_MIDI_LIBRARY
  midiOut.sendControlChange(cc,0,ch+1);
#else
  Serial.write(uint8_t(0xb0|ch));Serial.write(cc);Serial.write(uint8_t(0));
#endif
 }
 Serial.flush();
 delay(100); // measured from last transmitted byte
 // Reset all playback state
 // and discard stale RX data without resetting the microcontroller.
 resetDecoder();clearQueue();
 sx=terminateSx=panic=waiting=false;
 panicCh=panicCC=panicByte=0;
 clockMode=clockArmed=clockRunning=clockStop=false;
 clockTempo=500000;clockPhase=pulseNumerator=0;
 intervalStart=intervalLength=intervalNominal=pulseAt=0;
 period=40000;frac=0;deadline=lastInput=0;highWater=5;
 while(rxRead()>=0){}
 rxOverflow();
 state=IDLE;resetRequested=false;
}
static FlowGate gate;
static void updateFlow(){
 ATOMIC_BLOCK(ATOMIC_RESTORESTATE){
  bool paused=gate.update(uint8_t(rxHead-rxTail),count,groups,startPending||lengthPending||frameRemaining||tempoBytes,panic||terminateSx||resetRequested);
  if(paused)PORTD|=_BV(PD4);else PORTD&=uint8_t(~_BV(PD4));
 }
}
void setup(){
 digitalWrite(4,HIGH);pinMode(4,OUTPUT); // not ready during initialization
 pinMode(LED_BUILTIN,OUTPUT);digitalWrite(LED_BUILTIN,LOW);
 Serial.begin(31250);
#ifdef USE_MIDI_LIBRARY
 midiOut.begin(MIDI_CHANNEL_OFF);
#endif
 rxBegin();updateFlow();
}
void loop(){
 if(rxOverflow())fail();
 // RX has priority. Bounded 8-byte batches interleave a single nonblocking
 // output step. A 32-byte budget prevents backlog from starving MIDI OUT.
 uint8_t received=0;
 for(;received<32 && !decoderBackpressure();){
  int b=rxRead();if(b<0)break;
  receive(uint8_t(b),micros());++received;
  if(resetRequested){PORTD|=_BV(PD4);resetTransport();updateFlow();return;}
  // Reevaluate at record boundaries and every eight bytes. The RX ISR
  // independently asserts RTS at its high-water threshold.
  if(!(startPending||lengthPending||frameRemaining||tempoBytes)||(received&7)==0)updateFlow();
  if((received&7)==0){if(rxOverflow())fail();service(micros());}
 }
 if(rxOverflow())fail();
 uint32_t now=micros();
 if(gate.paused)lastInput=now;
 if((state==STREAM||startPending)&&due(now,lastInput+2000000UL))fail();
 // If we did not fill the RX budget, spend extra idle cycles on MIDI OUT.
 // Keep the short TX queue guard: it bounds queued bytes ahead of STOP.
 const uint8_t work=received==32?2:8;
 for(uint8_t i=0;i<work;++i)service(micros());
 updateFlow();
 const uint8_t level=state==FAULT?HIGH:((state==STREAM||state==DRAIN)?((now>>18)&1):LOW);
 static uint8_t old=255;
 if(level!=old){digitalWrite(LED_BUILTIN,level);old=level;}
}
