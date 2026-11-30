#include <cassert>
#include "../GMIDI_MEGA2560/flow.hpp"
int main(){FlowGate g;assert(!g.update(0,0,0,false,false));assert(g.update(SERIAL_RX_BUFFER_SIZE*3/4,0,0,false,false));assert(!g.update(0,0,0,false,false));assert(g.update(0,1024,1,false,false));assert(g.update(0,700,1,false,false));assert(!g.update(0,512,1,false,false));assert(!g.update(0,1024,1,true,false));assert(g.update(0,0,0,false,true));assert(!g.update(0,0,0,false,false));}
