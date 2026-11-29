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
 std::cout<<"PASS 9 engine cases\n";
}
