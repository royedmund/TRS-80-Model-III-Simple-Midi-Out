#pragma once
#include <stdint.h>
#include "rx_ring.hpp"
struct FlowGate {
 bool paused=true;
 bool update(unsigned rx,uint16_t queued,uint16_t groups,bool partial,bool cleanup){
  if(cleanup||rx>=RxRing::HIGH||(!partial&&groups&&(queued>=2048||groups>=12)))paused=true;
  else if(rx<=RxRing::LOW&&(partial||!groups||(queued<=1024&&groups<=6)))paused=false;
  return paused;
 }
};
