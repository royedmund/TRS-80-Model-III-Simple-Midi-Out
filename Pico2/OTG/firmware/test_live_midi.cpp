#include "live_midi.hpp"
#include <cassert>
#include <vector>
#include <array>
int main(){LiveMidi m;std::vector<std::array<unsigned,4>> out;
 auto send=[&](uint8_t c,uint8_t a,uint8_t b,uint8_t d){out.push_back({c,a,b,d});return true;};
 for(uint8_t b: {0x90,60,100,64,80,0xf8,0xc0,7,0xf0,0x7e,0x7f,9,3,0xf7})assert(m.byte(b,send));
 assert(out.size()==5);assert((out[0]==std::array<unsigned,4>{9,0x90,60,100}));assert((out[1]==std::array<unsigned,4>{9,0x90,64,80}));assert((out[2]==std::array<unsigned,4>{12,0xc0,7,0}));assert(out[3][0]==4&&out[4][0]==7);
 m.reset();out.clear();for(uint8_t b:{0xf0,0x41,1,2,3,0xf7,60,90})m.byte(b,send);assert(out.empty());
}
