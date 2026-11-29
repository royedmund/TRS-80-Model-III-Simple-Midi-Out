#include "upload.hpp"
#include <cassert>
#include <vector>
#include <iostream>
static uint8_t file[FileCap];
int main(){
 uint16_t c=0xffff;for(char b:std::string("123456789"))c=crc16(c,b);assert(c==0x29b1);
 // tempo track, two melody tracks with independent running status
 std::vector<uint8_t> f={77,84,104,100,0,0,0,6,0,1,0,3,0,96,
 77,84,114,107,0,0,0,11,0,255,81,3,7,161,32,96,255,47,0,
 77,84,114,107,0,0,0,11,0,144,60,80,96,60,0,0,255,47,0,
 77,84,114,107,0,0,0,11,48,145,64,70,48,64,0,0,255,47,0};
 Upload u(file);assert(u.byte(0xa5)==6);c=0xffff;
 for(unsigned i=0;i<4;++i){uint8_t b=uint32_t(f.size())>>(8*i);c=crc16(c,b);assert(!u.byte(b));}
 assert(!u.byte(c>>8));assert(u.byte(c)==6);assert(!u.byte(0x42));c=0xffff;
 for(auto b:f){c=crc16(c,b);assert(!u.byte(b));}assert(!u.byte(c>>8));assert(u.byte(c)==6&&u.phase==Upload::Ready);
 Smf s;assert(s.validate(file,u.size));assert(s.format==1&&s.nt==3);Smf::Event e;SmfTime t;t.ppqn=s.ppqn;
 std::vector<uint64_t> times;std::vector<int> notes;
 int r;while((r=s.next(e))>0){assert(t.advance(e.tick));if(e.status==255&&e.meta==81)t.tempo=Smf::be(e.body,3);if(e.status<240){times.push_back(t.us);notes.push_back(e.a);}}
 assert(r==0);assert((times==std::vector<uint64_t>{0,250000,500000,500000}));assert((notes==std::vector<int>{60,64,60,64}));
 assert(!s.validate(file,u.size-1));
 file[u.size]=0;assert(s.validate(file,u.size+1));file[u.size]=1;assert(!s.validate(file,u.size+1));
 file[9]=2;assert(!s.validate(file,u.size));file[9]=1;
 assert(u.byte(0x55)==0x80+f.size()*100/FileCap);assert(u.byte(0x18)==0x12&&u.phase==Upload::Idle);
 assert(u.byte(0xa5)==6);for(int i=0;i<4;++i)u.byte(0);u.byte(0);assert(u.byte(0)==0x16);
 SmfTime z;z.ppqn=96;for(unsigned i=1;i<=96;++i)assert(z.advance(i));assert(z.us==500000&&z.rem==0);
 z.tempo=1000000;assert(z.advance(192)&&z.us==1500000);
 SmfTime clk;clk.ppqn=96*24;for(unsigned i=0;i<=24;++i)assert(clk.advance(i*96));assert(clk.us==500000);
 std::cout<<"PASS native SMF parser, merge, timing, upload, CRC and rejection\n";
}
