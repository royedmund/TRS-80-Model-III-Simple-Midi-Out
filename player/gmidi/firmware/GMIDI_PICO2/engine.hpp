// GMIDI Pico 2 v1.1. Transport derived from Nano v0.5; native hardware adapter.
// Platform supplies midiWrite/midiReady/midiFlush/bridgeDelay/rxDiscard.
#pragma once
#include <cstdint>
#ifndef CLOCK_LEAD_US
#define CLOCK_LEAD_US 80000UL
#endif
static_assert(CLOCK_LEAD_US>=40000UL&&CLOCK_LEAD_US<=160000UL,"Choose 40-160 ms");
// Legacy FD/F9 modes retain their original 160 ms lead. Framed modes use
// the configured lower lead; actual latency and underruns depend on the host.
constexpr uint32_t LEGACY_LEAD=160000UL;
constexpr uint16_t CAP=16384, MASK=CAP-1;
uint8_t q[CAP];
uint16_t head=0,tail=0,count=0,groups=0;
uint32_t deadline=0,lastInput=0,period=40000;
uint8_t frac=0;
bool sx=false,terminateSx=false,waiting=false,cleanupActive=false;
enum State:uint8_t {RAW,STREAM,DRAIN,FAULT}; State state=RAW;
uint8_t panicCh=0,panicCC=0,panicByte=0,panicData=0;
static bool due(uint32_t a,uint32_t b){return int32_t(a-b)>=0;}
// Clock phase is measured in units of 1/24 microsecond modulo the tempo.
// Each LDOS interval advances nominal time but is stretched to the actual
// scheduler deadline (including slew). No clock pulses during rebuffering.
static bool clockProtocol=false;
static bool clockMode=false, clockArmed=false, clockRunning=false, clockStop=false;
static uint8_t tempoBytes=0;
// Framed wire decoder: a group is not eligible for playback until every
// advertised data byte is received. FIFO retains the existing compact
// internal token representation; wire tags never reach the DIN output.
static bool framed=false, startPending=false, lengthPending=false, finalFrame=false;
static uint8_t frameRemaining=0;
static bool picoBurst=false, runPending=false;
static void resetDecoder(){framed=startPending=lengthPending=finalFrame=false;frameRemaining=0;tempoBytes=0;picoBurst=runPending=false;}
static uint32_t clockTempo=500000, clockPhase=0, pulseNumerator=0;
static uint32_t activeLead=LEGACY_LEAD;
static uint8_t highWater=5;
static uint32_t intervalStart=0, intervalLength=0, intervalNominal=0, pulseAt=0;
static void cancelClock(){
 if(clockArmed)clockStop=true;
 clockMode=clockArmed=clockRunning=false;intervalNominal=0;tempoBytes=0;
}
static void setTempo(uint32_t t){
 // Outside a practical 10–600 BPM range, disable clock only, keep music.
 if(t<100000UL||t>6000000UL){cancelClock();return;}
 clockPhase=uint32_t(uint64_t(clockPhase)*t/clockTempo);
 clockTempo=t;
}
static void schedulePulse(){
 // 24-unit phase -> microseconds, then map onto actual slewed interval.
 uint32_t u=(pulseNumerator+23)/24;
 pulseAt=intervalStart+uint32_t((uint64_t(u)*intervalLength+intervalNominal-1)/intervalNominal);
}
static void clockInterval(uint32_t begin,uint32_t end,uint32_t nominal){
 if(!clockRunning)return;
 intervalStart=begin;intervalLength=end-begin;intervalNominal=nominal;
 pulseNumerator=clockTempo-clockPhase;
 // At 10-600 BPM this loop executes at most ten times.
 clockPhase+=nominal*24UL;
 while(clockPhase>=clockTempo)clockPhase-=clockTempo;
 if(pulseNumerator<=nominal*24UL)schedulePulse();
}
static bool serviceClock(uint32_t now){
 if(clockStop){midiWrite(0xfc);clockStop=false;return true;}
 if(!clockRunning||!intervalNominal||pulseNumerator>intervalNominal*24UL)return false;
 if(!due(now,pulseAt))return false;
 midiWrite(0xf8);pulseNumerator+=clockTempo;
 if(pulseNumerator<=intervalNominal*24UL)schedulePulse();
 return true;
}
static void clearQueue(){head=tail=count=groups=0;waiting=false;}
static void requestPanic(){resetDecoder();cancelClock();clearQueue();terminateSx|=sx;cleanupActive=true;panicCh=panicCC=panicByte=0;}
static void fail(){requestPanic();state=FAULT;}
static void start(uint8_t b,uint32_t now){
 if(state!=RAW||count||sx||cleanupActive)requestPanic();else clearQueue();
 resetDecoder();
 clockMode=clockProtocol=(b==0xf5||b==0xf4);clockArmed=clockRunning=false;clockPhase=0;clockTempo=500000;intervalNominal=0;tempoBytes=0;
 period=(b==0xfd||b==0xf5)?40000UL:33333UL;frac=0;
 activeLead=clockProtocol?CLOCK_LEAD_US:LEGACY_LEAD;
 highWater=uint8_t((activeLead+period-1)/period+1);
 deadline=now+activeLead;lastInput=now;state=STREAM;
}
static void put(uint8_t b){if(count==CAP){fail();return;}q[head]=b;head=(head+1)&MASK;++count;}
static void commitFrame(){
 put(finalFrame?0xfa:0xf8);if(state==FAULT)return;
 ++groups;if(finalFrame)state=DRAIN;
}
static bool resetRequested=false;
static void receive(uint8_t b,uint32_t now){
 // Private GMIDI v0.3 CLEAR, reserved outside legal song payload.
 if(b==0xfe){resetRequested=true;return;}
 // Explicit abort works even in the middle of a record. Reserved F6
 // cannot occur in supported MIDI payloads or tempo/length fields.
 if(b==0xfc){requestPanic();state=RAW;return;}
 if(b==0xf6){startPending=true;lastInput=now;return;}
 if(startPending){
  startPending=false;
  const bool burst=b==89||b==94;
  if(b!=25&&b!=30&&!burst){fail();return;}
  start((b==25||b==89)?0xf5:0xf4,now);framed=true;picoBurst=burst;
  if(burst)highWater=12;
  return;
 }
 if(framed){
  if(state==FAULT||state==DRAIN)return;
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
  if(runPending){
   runPending=false;
   if(!b||b>8||b>CAP-count){fail();return;}
   for(uint8_t i=0;i<b;++i)put(0xf8);
   groups+=b;return;
  }
  if(picoBurst&&b==0xf4){runPending=true;return;}
  if(b==0xf1){tempoBytes=6;put(b);return;}
  if(b==0xf2||b==0xf3){finalFrame=b==0xf3;lengthPending=true;return;}
  fail();return;
 }
 // Legacy raw and v0.3 tick-delimited playback, plus v0.1 clock mode.
 if(b==0xfd||b==0xf9||b==0xf5||b==0xf4){start(b,now);return;}
 if(state==FAULT||state==DRAIN)return;
 if(state==STREAM){
  lastInput=now;
  if(clockProtocol){
   if(tempoBytes){if(b>15){fail();return;}--tempoBytes;}
   else if(b==0xf1)tempoBytes=6;
  }
  put(b);if(state==FAULT)return;
  if(b==0xf8||b==0xfa)++groups;if(b==0xfa)state=DRAIN;
 }
 else if(b!=0xf8&&b!=0xfa)put(b);
}
static void sendMusic(uint8_t b){
 midiWrite(b);
 if(b==0xf0)sx=true;
 else if(b>=0x80&&b<0xf8)sx=false;
}
// Bounded cleanup; no held-note scan. All Sound Off, sustain, sostenuto,
// hold2 and All Notes Off. At most 240 bytes plus SysEx close/clock stop.
static void servicePanic(){
 if(terminateSx){midiWrite(0xf7);sx=terminateSx=false;return;}
 if(panicByte){midiWrite(panicByte==1?panicData:0);if(++panicByte==3)panicByte=0;return;}
 if(panicCh==16){cleanupActive=false;return;}
 static constexpr uint8_t cc[]={120,64,66,67,123};
 midiWrite(0xb0|panicCh);panicData=cc[panicCC++];panicByte=1;
 if(panicCC==5){panicCC=0;++panicCh;}
}
static void service(uint32_t now){
 if(!midiReady())return;
 if(serviceClock(now))return;
 if(cleanupActive||terminateSx){servicePanic();return;}
 if(state==FAULT)return;
 if(state!=RAW){
  if(clockMode&&!clockArmed&&groups&&due(now,deadline-2000UL)){
   if(due(now,deadline-1000UL))deadline=now+2000UL;
   clockArmed=true;waiting=false;midiWrite(0xfa);return;
  }
  if(!due(now,deadline))return;
  if(!groups){waiting=true;return;}
  if(waiting){deadline=now;waiting=false;}
  if(clockMode&&!clockRunning){clockRunning=true;midiWrite(0xf8);return;}
 }
 if(!count)return;
 uint8_t b=q[tail];tail=(tail+1)&MASK;--count;
 if(state!=RAW&&clockProtocol&&b==0xf1){
  if(count<6){fail();return;}
  uint32_t t=0;for(uint8_t i=0;i<6;++i){uint8_t n=q[tail];tail=(tail+1)&MASK;--count;if(n>15){fail();return;}t=(t<<4)|n;}
  if(clockMode)setTempo(t);return;
 }
 if(state!=RAW&&b==0xf8){
  --groups;uint32_t begin=deadline, nominal=period;
  if(period==33333UL&&++frac==3){++nominal;frac=0;}
  deadline+=nominal;
  if(groups>highWater)deadline-=200;else if(!picoBurst&&groups<2)deadline+=200;
  clockInterval(begin,deadline,nominal);return;
 }
 if(state!=RAW&&b==0xfa){--groups;requestPanic();state=RAW;return;}sendMusic(b);
}
// CLEAR is intentionally blocking only during reset, never during music.
// No bytes from the abandoned song may be forwarded after this point.
static void resetTransport(){
 const bool stop=clockArmed||clockRunning||clockStop;
 const bool endSx=sx||terminateSx;
 requestPanic();
 midiFlush(); // drain any bytes already in the hardware UART
 if(endSx)midiWrite(0xf7);
 if(stop)midiWrite(0xfc);
 for(uint8_t ch=0;ch<16;++ch){
  midiWrite(0xb0|ch);midiWrite(64);midiWrite(uint8_t(0));
  midiWrite(0xb0|ch);midiWrite(120);midiWrite(uint8_t(0));
  midiWrite(0xb0|ch);midiWrite(123);midiWrite(uint8_t(0));
 }
 midiFlush();
 bridgeDelay(100); // measured from last transmitted byte
 // Reset all playback state
 // and discard stale RX data without resetting the microcontroller.
 resetDecoder();clearQueue();

 sx=terminateSx=cleanupActive=waiting=false;
 panicCh=panicCC=panicByte=panicData=0;
 clockProtocol=clockMode=clockArmed=clockRunning=clockStop=false;
 clockTempo=500000;clockPhase=pulseNumerator=0;
 intervalStart=intervalLength=intervalNominal=pulseAt=0;
 period=40000;frac=0;deadline=lastInput=0;activeLead=LEGACY_LEAD;highWater=5;
 rxDiscard();
 state=RAW;resetRequested=false;
}
