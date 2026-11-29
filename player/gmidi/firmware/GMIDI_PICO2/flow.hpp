#pragma once
#include <cstdint>
// Active-low RTS at TTL input to MAX3232. Hysteresis protects both
// buffers, and prevents unbounded musical lookahead at low event density.
// Pause on ANY high threshold; resume only when ALL low thresholds hold.
struct FlowGate {
 bool paused=true;
 bool update(unsigned rx, unsigned queued, unsigned groups, bool resetting=false){
  if(resetting||rx>=3072||queued>=12288||groups>=24) paused=true;
  else if(rx<=1024&&queued<=4096&&groups<=12) paused=false;
  return paused;
 }
};
