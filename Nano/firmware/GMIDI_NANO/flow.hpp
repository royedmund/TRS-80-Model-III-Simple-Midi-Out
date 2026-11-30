#pragma once
#include <stdint.h>
// Only pause playback queue at complete-record boundaries, with a
// playable group available. Otherwise a partial frame could deadlock.
// RX ring high-water may pause at any byte; foreground keeps draining it.
struct FlowGate {
 bool paused=true;
 bool update(uint8_t rx,uint16_t queued,uint16_t groups,bool partial,bool cleanup){
  if(cleanup||rx>=192||(!partial&&groups&&(queued>=256||groups>=6)))paused=true;
  else if(rx<=64&&(partial||!groups||(queued<=128&&groups<=3)))paused=false;
  return paused;
 }
};
