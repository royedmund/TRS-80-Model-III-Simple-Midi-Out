#pragma once
#include <stdint.h>
#ifndef SERIAL_RX_BUFFER_SIZE
#define SERIAL_RX_BUFFER_SIZE 64
#endif
struct FlowGate {
 bool paused=true;
 bool update(unsigned rx,uint16_t queued,uint16_t groups,bool partial,bool cleanup){
  constexpr unsigned hi=SERIAL_RX_BUFFER_SIZE*3/4,lo=SERIAL_RX_BUFFER_SIZE/4;
  if(cleanup||rx>=hi||(!partial&&groups&&(queued>=1024||groups>=12)))paused=true;
  else if(rx<=lo&&(partial||!groups||(queued<=512&&groups<=6)))paused=false;
  return paused;
 }
};
