#include <cassert>
#include "../GMIDI_MEGA2560/flow.hpp"
int main(){
 RxRing r; assert(r.pop()==-1);
 for(unsigned round=0;round<4;++round){
  for(unsigned i=0;i<1023;++i)r.push(uint8_t(i));
  assert(r.used()==1023&&!r.fault);
  r.push(99);assert(r.fault&&r.used()==1023);
  for(unsigned i=0;i<1023;++i)assert(r.pop()==uint8_t(i));
  assert(r.pop()==-1);r.clear();
 }
 FlowGate g;assert(!g.update(0,0,0,false,false));
 assert(g.update(768,0,0,false,false));assert(g.update(257,0,0,false,false));
 assert(!g.update(256,0,0,false,false));
 assert(g.update(0,2048,1,false,false));assert(g.update(0,1025,1,false,false));
 assert(!g.update(0,1024,1,false,false));assert(!g.update(0,2048,1,true,false));
 assert(g.update(0,0,0,false,true));assert(!g.update(0,0,0,false,false));
}
