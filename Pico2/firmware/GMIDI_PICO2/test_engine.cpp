// Host-only engine tests (not physical UART/clock measurements).
#include <cassert>
#include <vector>
#include <algorithm>
#include <iostream>
#include <cstdint>
static std::vector<uint8_t> wire;
static uint32_t slept=0;
static bool ready=true;
static bool midiReady(){return ready;}
static void midiWrite(uint8_t b){wire.push_back(b);}
static void midiFlush(){}
static void bridgeDelay(unsigned ms){slept+=ms;}
static void rxDiscard(){}
#include "engine.hpp"
#include "flow.hpp"
static void input(std::initializer_list<uint8_t> bytes,uint32_t now){for(auto b:bytes)receive(b,now);}
static void pump(uint32_t now,unsigned n=400){for(unsigned i=0;i<n;++i)service(now);}
static void reset(){resetTransport();wire.clear();slept=0;}
int main(){
 reset();input({0x90,60,100,60,0},0);pump(0);
 assert((wire==std::vector<uint8_t>{0x90,60,100,60,0}));
 reset();input({0xf6,25,0xf2,3,0x90,60},0);pump(100000);
 assert(wire.empty());
 input({100},100000);pump(100000);pump(102000);
 const std::vector<uint8_t> note={0x90,60,100};
 assert(std::search(wire.begin(),wire.end(),note.begin(),note.end())!=wire.end());
 reset();input({0xfd,0x90,64,88,0xf8},0);pump(160000);
 assert((wire==std::vector<uint8_t>{0x90,64,88}));
 reset();input({0x90,60,100},0);ready=false;pump(0);assert(wire.empty());
 ready=true;pump(0);assert(wire.size()==3);
 reset();input({0xf0,0x7e},0);pump(0);
 input({0xfe},0);assert(resetRequested);resetTransport();
 assert(slept==100&&state==RAW&&count==0&&groups==0&&!sx&&!resetRequested);
 assert(wire[2]==0xf7);assert(wire.size()==3+144);
 reset();input({0xf6,30,0xf2,128},0);assert(state==FAULT);pump(0);assert(wire.size()==240);
 reset();input({0xf6,25,0xf2,3,0x90,60,100,0xfc},0);pump(0);
 assert(state==RAW&&count==0&&wire.size()==240);
 reset();for(unsigned i=0;i<CAP+1;++i)receive(60,0);assert(state==FAULT);
 reset();input({0xf6,25,0xf3,3,0x90,60,0},0);pump(78000);pump(80000);
 assert(state==RAW);assert(wire.front()==0xfa);
 // Compare identical event/tick sequence with and without compact empty groups.
 for(uint8_t rate:{uint8_t(25),uint8_t(30)}){
  auto song=[&](bool burst){
   reset();input({0xf6,uint8_t(rate+(burst?64:0)),0xf2,3,0x90,60,100},0);
   if(burst)input({0xf4,7},0);else for(int i=0;i<7;++i)input({0xf2,0},0);
   input({0xf3,3,0x80,60,0},0);
   // Sample at 100us; compare musical stream and pulse count, not exact
   // timestamp: v1.1 burst has different queue-slew thresholds.
   for(uint32_t now=0;now<600000;now+=100)pump(now,3);
   assert(state==RAW&&!cleanupActive);return wire;
  };
  auto normal=song(false),burst=song(true);
  auto music=[](std::vector<uint8_t> v){v.erase(std::remove(v.begin(),v.end(),0xf8),v.end());return v;};
  assert(music(normal)==music(burst));
  assert(std::count(normal.begin(),normal.end(),0xf8)==std::count(burst.begin(),burst.end(),0xf8));
 }
 reset();input({0xf6,89,0xf4},0);pump(100000);assert(wire.empty()&&runPending);
 input({0},100000);assert(state==FAULT);
 reset();input({0xf6,94,0xf4,9},0);assert(state==FAULT);
 reset();input({0xf6,25,0xf4,8},0);assert(state==FAULT);
 reset();input({0xf6,89,0xf4,8,0xfc},0);pump(0);assert(state==RAW&&count==0&&!picoBurst);
 reset();input({0xf6,94,0xf4},0);input({0xfe},0);resetTransport();assert(!picoBurst&&!runPending&&state==RAW);
 reset();input({0xf6,89},0);
 for(unsigned i=0;i<CAP/8;++i)input({0xf4,8},0);
 assert(count==CAP&&groups==CAP);
 input({0xf4,8},0);assert(state==FAULT&&count==0);
 FlowGate gate;
 assert(!gate.update(0,0,0)); // initial ready
 assert(gate.update(3072,0,0));assert(gate.update(1025,0,0));assert(!gate.update(1024,0,0));
 assert(gate.update(0,12288,0));assert(gate.update(0,4097,0));assert(!gate.update(0,4096,0));
 assert(gate.update(0,0,24));assert(gate.update(0,0,13));assert(!gate.update(0,0,12));
 assert(gate.update(0,0,0,true));assert(!gate.update(0,0,0));
 assert(gate.update(3072,12288,24));assert(gate.update(0,4096,13));assert(!gate.update(1024,4096,12));
 // Exercise actual queue growth/drain, including compact F4 runs.
 reset();input({0xf6,89},0);for(unsigned i=0;i<3;++i)input({0xf4,8},0);
 assert(gate.update(0,count,groups));for(uint32_t now=0;now<650000;now+=100){pump(now,3);gate.update(0,count,groups);}
 assert(groups<=12&&!gate.paused&&state==STREAM);
 std::cout<<"PASS 23 engine/flow cases\n";
}
